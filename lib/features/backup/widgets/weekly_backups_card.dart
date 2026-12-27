import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../core/database/services/backup_service.dart';

/// Automatic copies, each with a button to restore it.
class WeeklyBackupsCard extends StatelessWidget {
  final List<WeeklyBackup> backups;
  final String Function(DateTime date) formatDate;
  final ValueChanged<WeeklyBackup>? onRestore;

  const WeeklyBackupsCard({
    super.key,
    required this.backups,
    required this.formatDate,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Copies automatiques',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.palette.text,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Désinstaller l’application efface ces copies. Pour en garder une '
            'ailleurs, utilisez « Sauvegarder ».',
            style: TextStyle(
              fontSize: 12,
              color: context.palette.secondaryText,
            ),
          ),
          const SizedBox(height: 8),
          for (final backup in backups)
            Row(
              children: [
                Expanded(
                  child: Text(
                    formatDate(backup.createdAt),
                    style: TextStyle(
                      fontSize: 13,
                      color: context.palette.text,
                    ),
                  ),
                ),
                TextButton(
                  onPressed:
                      onRestore == null ? null : () => onRestore!(backup),
                  child: const Text('Restaurer cette copie'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
