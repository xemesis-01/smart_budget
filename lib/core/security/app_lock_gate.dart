
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'pin_service.dart';
import '../preferences/app_preferences.dart';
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

  /// The app content is only built after the first unlock, then kept alive
  /// behind the lock screen so that a form being filled in is not lost.
  bool _contentStarted = false;

  Duration get _delay => AppPreferencesStore.current.lockDelay.duration;

  /// "Immediate" applies when leaving the app. While it stays on screen
  /// without being used, it still locks after one minute.
  Duration get _inactivityDelay =>
      _delay == Duration.zero ? const Duration(minutes: 1) : _delay;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    AppPreferencesStore.notifier.addListener(_startInactivityTimer);

    pinExists = pinService.hasPin();
  }

  void _unlock() {
    setState(() {
      isUnlocked = true;
      _contentStarted = true;
    });
    _startInactivityTimer();
    _checkWeeklyBackup();
  }

  void _lock() {
    inactivityTimer?.cancel();
    setState(() => isUnlocked = false);
  }

  bool get _isContentHidden => _contentStarted && !isUnlocked;

  // Registered before the router, this observer receives "back" first: it
  // must not close a page hidden behind the lock screen.
  @override
  Future<bool> didPopRoute() async {
    if (!_isContentHidden) return false;
    await SystemNavigator.pop();
    return true;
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

    inactivityTimer = Timer(_inactivityDelay, () {
      if (mounted && isUnlocked) _lock();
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
      if (_delay == Duration.zero) _lock();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      final backgroundDuration = lastActivity == null
          ? Duration.zero
          : DateTime.now().difference(lastActivity!);

      if (backgroundDuration >= _inactivityDelay) {
        _lock();
      } else {
        _startInactivityTimer();
      }
    }
  }

  @override
  void dispose() {
    inactivityTimer?.cancel();

    AppPreferencesStore.notifier.removeListener(_startInactivityTimer);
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
                pinExists = Future<bool>.value(true);
                _unlock();
              },
            ),
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [
            if (_contentStarted)
              Offstage(
                offstage: !isUnlocked,
                child: ExcludeFocus(
                  excluding: !isUnlocked,
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (_) => _resetInactivityTimer(),
                    child: widget.child,
                  ),
                ),
              ),
            if (!isUnlocked)
              // Its own messenger: messages of the hidden pages stay hidden.
              ScaffoldMessenger(child: LockScreen(onUnlocked: _unlock)),
          ],
        );
      },
    );
  }
}
