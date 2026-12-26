import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/backup_service.dart';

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

  @override
  void initState() {
    super.initState();
    _loadLastAutomaticBackup();
  }

  Future<void> _loadLastAutomaticBackup() async {
    try {
      final lastBackup = await BackupService.getLastWeeklyBackupDate();
      if (!mounted) return;
      setState(() {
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

  Future<void> _restoreBackup() async {
    if (_isBackingUp || _isRestoring) return;

    setState(() => _isRestoring = true);

    PreparedBackup? preparedBackup;

    try {
      preparedBackup = await BackupService.prepareRestore();

      if (preparedBackup == null) return;
      if (!mounted) return;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Remplacer les données actuelles ?'),
          content: const Text(
            'La restauration remplacera les données financières actuellement '
            'enregistrées sur cet appareil par celles de la sauvegarde choisie. '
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

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: const Text('Restauration terminée'),
            content: const Text(
              'Les données ont été restaurées. Smart Budget doit maintenant '
              'se fermer pour recharger correctement la base de données. '
              'Rouvrez l’application ensuite.',
            ),
            actions: [
              FilledButton(
                onPressed: () => SystemNavigator.pop(),
                child: const Text('Fermer l’application'),
              ),
            ],
          ),
        ),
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
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Sauvegarde et restauration',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xFF172033),
          ),
        ),
        backgroundColor: const Color(0xFFF8FAFC),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Protégez vos données financières',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFBFDBFE),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.cloud_done_outlined,
                    color: Color(0xFF2563EB),
                    size: 30,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Vos données restent privées',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF172033),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Les sauvegardes sont conservées localement sur votre appareil. '
                    'Aucun compte ni service en ligne n’est nécessaire.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Sauvegarde',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF172033),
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
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFD8E1ED),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    color: Color(0xFF2563EB),
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Sauvegarde automatique',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF172033),
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Une copie locale est créée tous les 7 jours à l’ouverture de l’application.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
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
                                ? const Color(0xFF16A34A)
                                : const Color(0xFF64748B),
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
                        ? const Color(0xFF16A34A)
                        : const Color(0xFF64748B),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD8E1ED),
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
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  icon,
                  color: const Color(0xFF2563EB),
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
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF172033),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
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
                foregroundColor: const Color(0xFF2563EB),
                side: const BorderSide(
                  color: Color(0xFFBFDBFE),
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
