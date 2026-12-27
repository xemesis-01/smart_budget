import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/database/app_database.dart';
import '../../core/database/services/backup_service.dart';
import '../../app/theme/app_palette.dart';
import 'widgets/weekly_backups_card.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _isBackingUp = false;
  bool _isRestoring = false;
  DateTime? _lastAutomaticBackup;
  bool _isCheckingAutomaticBackup = true;
  bool _automaticBackupCheckFailed = false;
  List<WeeklyBackup> _weeklyBackups = [];

  @override
  void initState() {
    super.initState();
    _loadLastAutomaticBackup();
  }

  Future<void> _loadLastAutomaticBackup() async {
    try {
      final lastBackup = await BackupService.getLastWeeklyBackupDate();
      final weeklyBackups = await BackupService.getWeeklyBackups();
      if (!mounted) return;
      setState(() {
        _weeklyBackups = weeklyBackups;
        _lastAutomaticBackup = lastBackup;
        _isCheckingAutomaticBackup = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _automaticBackupCheckFailed = true;
        _isCheckingAutomaticBackup = false;
      });
    }
  }

  String _formatBackupDate(DateTime date) {
    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');
    final year = localDate.year.toString();
    final hour = localDate.hour.toString().padLeft(2, '0');
    final minute = localDate.minute.toString().padLeft(2, '0');
    return '$day/$month/$year à $hour:$minute';
  }

  Future<void> _createManualBackup() async {
    if (_isBackingUp) return;

    setState(() => _isBackingUp = true);

    try {
      final savedFile = await BackupService.createManualBackup(
        database: appDatabase,
      );

      if (!mounted) return;

      if (savedFile != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sauvegarde enregistrée avec succès.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Impossible de créer la sauvegarde. Veuillez réessayer.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBackingUp = false);
      }
    }
  }

  Future<void> _showRestartDialog({
    required String title,
    required String message,
  }) =>
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              FilledButton(
                onPressed: () => SystemNavigator.pop(),
                child: const Text('Fermer l’application'),
              ),
            ],
          ),
        ),
      );

  /// Restores [weeklyBackup], or a file chosen by the user when it is null.
  Future<void> _restoreBackup([WeeklyBackup? weeklyBackup]) async {
    if (_isBackingUp || _isRestoring) return;

    setState(() => _isRestoring = true);

    PreparedBackup? preparedBackup;

    try {
      preparedBackup = weeklyBackup == null
          ? await BackupService.prepareRestore()
          : await BackupService.prepareWeeklyRestore(weeklyBackup);

      if (preparedBackup == null) return;
      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Remplacer les données actuelles ?'),
          content: Text(
            'La restauration remplacera les données financières actuellement '
            'enregistrées sur cet appareil par celles de la sauvegarde '
            '${weeklyBackup == null ? 'choisie' : 'du ${_formatBackupDate(weeklyBackup.createdAt)}'}. '
            'Le PIN de sécurité ne sera pas modifié.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Continuer'),
            ),
          ],
        ),
      );

      if (confirmed != true) return;

      final backupToRestore = preparedBackup;
      preparedBackup = null;

      await BackupService.restorePreparedBackup(
        database: appDatabase,
        backup: backupToRestore,
      );

      if (!mounted) return;

      await _showRestartDialog(
        title: 'Restauration terminée',
        message: 'Les données ont été restaurées. Smart Budget doit maintenant '
            'se fermer pour recharger correctement la base de données. '
            'Rouvrez l’application ensuite.',
      );
    } on RestartRequiredException {
      if (!mounted) return;

      await _showRestartDialog(
        title: 'Restauration impossible',
        message: 'La sauvegarde n’a pas été restaurée. Vos données actuelles '
            'sont conservées, mais Smart Budget doit se fermer pour les '
            'rouvrir. Relancez l’application ensuite.',
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Impossible de restaurer cette sauvegarde. '
            'Les données actuelles ont été protégées.',
          ),
        ),
      );
    } finally {
      if (preparedBackup != null) {
        await BackupService.discardPreparedBackup(preparedBackup);
      }

      if (mounted) {
        setState(() => _isRestoring = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        title: Text(
          'Sauvegarde et restauration',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: context.palette.text,
          ),
        ),
        backgroundColor: context.palette.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Protégez vos données financières',
              style: TextStyle(
                fontSize: 14,
                color: context.palette.secondaryText,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: context.palette.infoSurface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: context.palette.infoBorder,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.cloud_done_outlined,
                    color: context.palette.accent,
                    size: 30,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Vos données restent privées',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: context.palette.text,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Les sauvegardes sont conservées localement sur votre appareil. '
                    'Aucun compte ni service en ligne n’est nécessaire.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: context.palette.bodyText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Sauvegarde',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.palette.text,
              ),
            ),
            const SizedBox(height: 12),
            _BackupOptionCard(
              icon: Icons.backup_outlined,
              title: 'Créer une sauvegarde',
              subtitle: 'Enregistrer une copie de vos données',
              buttonLabel:
                  _isBackingUp ? 'Préparation...' : 'Sauvegarder',
              onTap: _isBackingUp ? null : _createManualBackup,
            ),
            const SizedBox(height: 14),
            _BackupOptionCard(
              icon: Icons.restore_rounded,
              title: 'Restaurer une sauvegarde',
              subtitle: 'Récupérer vos données depuis une copie',
              buttonLabel: _isRestoring ? 'Vérification...' : 'Restaurer',
              onTap: _isBackingUp || _isRestoring ? null : _restoreBackup,
            ),
            if (_weeklyBackups.isNotEmpty) ...[
              const SizedBox(height: 14),
              WeeklyBackupsCard(
                backups: _weeklyBackups,
                formatDate: _formatBackupDate,
                onRestore:
                    _isBackingUp || _isRestoring ? null : _restoreBackup,
              ),
            ],
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.palette.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: context.palette.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    color: context.palette.accent,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sauvegarde automatique',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.palette.text,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Une copie locale est créée tous les 7 jours à l’ouverture de l’application.',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.palette.secondaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isCheckingAutomaticBackup
                              ? 'Vérification de la dernière sauvegarde...'
                              : _automaticBackupCheckFailed
                                  ? 'Impossible de vérifier la sauvegarde automatique.'
                                  : _lastAutomaticBackup != null
                                      ? 'Dernière sauvegarde réussie : ${_formatBackupDate(_lastAutomaticBackup!)}'
                                      : 'Aucune sauvegarde automatique détectée sur cet appareil.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _lastAutomaticBackup != null
                                ? context.palette.positive
                                : context.palette.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _lastAutomaticBackup != null
                        ? Icons.check_circle_outline_rounded
                        : Icons.info_outline_rounded,
                    color: _lastAutomaticBackup != null
                        ? context.palette.positive
                        : context.palette.secondaryText,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackupOptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback? onTap;

  const _BackupOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: context.palette.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: context.palette.infoSurface,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: context.palette.accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.palette.text,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.palette.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                foregroundColor: context.palette.accent,
                side: BorderSide(
                  color: context.palette.infoBorder,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: Text(buttonLabel),
            ),
          ),
        ],
      ),
    );
  }
}
