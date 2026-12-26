
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'pin_service.dart';
import '../database/app_database.dart';
import '../database/services/backup_service.dart';
import '../../features/settings/presentation/lock_screen.dart';
import '../../features/settings/presentation/change_pin_screen.dart';

class AppLockGate extends StatefulWidget {
  final Widget child;

  const AppLockGate({
    super.key,
    required this.child,
  });

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate>
    with WidgetsBindingObserver {
  final PinService pinService = PinService();

  late Future<bool> pinExists;

  bool isUnlocked = false;

  Timer? inactivityTimer;

  DateTime? lastActivity;

  static const Duration lockDuration = Duration(minutes: 1);

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    pinExists = pinService.hasPin();
  }


  void _checkWeeklyBackup() {
    unawaited(() async {
      try {
        await BackupService.createWeeklyBackupIfDue(
          database: appDatabase,
        );
      } catch (_) {
        // A backup failure must never prevent access to the app.
      }
    }());
  }

  void _startInactivityTimer() {
    inactivityTimer?.cancel();

    if (!isUnlocked) return;

    lastActivity = DateTime.now();

    inactivityTimer = Timer(lockDuration, () {
      if (!mounted || !isUnlocked) return;

      setState(() {
        isUnlocked = false;
      });
    });
  }

  void _resetInactivityTimer() {
    if (!isUnlocked) return;

    _startInactivityTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!isUnlocked) return;

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      lastActivity ??= DateTime.now();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      final backgroundDuration = lastActivity == null
          ? Duration.zero
          : DateTime.now().difference(lastActivity!);

      if (backgroundDuration >= lockDuration) {
        inactivityTimer?.cancel();

        setState(() {
          isUnlocked = false;
        });
      } else {
        _startInactivityTimer();
      }
    }
  }

  @override
  void dispose() {
    inactivityTimer?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: pinExists,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Impossible de vérifier la sécurité.',
              ),
            ),
          );
        }

        if (snapshot.data != true) {
          return PopScope(
            canPop: false,
            child: ChangePinScreen(
              onPinCreated: () {
                setState(() {
                  pinExists = Future<bool>.value(true);
                  isUnlocked = true;
                });
                _startInactivityTimer();
                _checkWeeklyBackup();
              },
            ),
          );
        }

        if (!isUnlocked) {
          return LockScreen(
            onUnlocked: () {
              setState(() {
                isUnlocked = true;
              });

              _startInactivityTimer();
              _checkWeeklyBackup();
            },
          );
        }

        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) {
            _resetInactivityTimer();
          },
          child: widget.child,
        );
      },
    );
  }
}
