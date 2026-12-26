import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/services/data_export_service.dart';
import '../../../core/database/services/pdf_export_service.dart';

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  final _service = DataExportService(appDatabase);

  /// Format being exported, or null when idle.
  String? _exporting;

  Future<void> _export(String format, Future<void> Function() action) async {
    if (_exporting != null) return;

    setState(() => _exporting = format);
    try {
      await action();
    } catch (_) {
      _message('Impossible de générer le fichier $format.');
    } finally {
      if (mounted) setState(() => _exporting = null);
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _fileName(String content, String extension) {
    final now = DateTime.now();
    return 'smart_budget_${content}_${now.year}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}.$extension';
  }

  Future<void> _exportPdf() async {
    final bytes = await PdfExportService.buildTransactionsReport(appDatabase);
    await Printing.sharePdf(bytes: bytes, filename: _fileName('rapport', 'pdf'));
  }

  Future<void> _exportXlsx() async => _save(
        await _service.buildWorkbook(),
        _fileName('donnees', 'xlsx'),
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );

  Future<void> _exportCsv() async => _save(
        await _service.buildCsv(),
        _fileName('transactions', 'csv'),
        'text/csv',
      );

  Future<void> _save(Uint8List bytes, String fileName, String mimeType) async {
    final saved = await FilePicker.saveFile(
      dialogTitle: 'Enregistrer l’export Smart Budget',
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
    if (saved != null) _message('Fichier enregistré avec succès.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Exportation des données',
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
              'Exportez vos informations financières',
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
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.file_download_outlined,
                    color: Color(0xFF2563EB),
                    size: 30,
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Vos données, votre contrôle',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF172033),
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Choisissez le format qui vous convient pour conserver '
                    'ou consulter vos informations financières.',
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
              'Format d’exportation',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF172033),
              ),
            ),
            const SizedBox(height: 12),
            _ExportFormatCard(
              icon: Icons.picture_as_pdf_outlined,
              title: 'Document PDF',
              subtitle: _exporting == 'PDF'
                  ? 'Préparation du rapport...'
                  : 'Pour lire ou imprimer un rapport financier',
              format: 'PDF',
              isLoading: _exporting == 'PDF',
              onTap: () => _export('PDF', _exportPdf),
            ),
            const SizedBox(height: 14),
            _ExportFormatCard(
              icon: Icons.table_chart_outlined,
              title: 'Fichier Excel',
              subtitle: 'Pour analyser vos données dans un tableur',
              format: 'XLSX',
              isLoading: _exporting == 'XLSX',
              onTap: () => _export('XLSX', _exportXlsx),
            ),
            const SizedBox(height: 14),
            _ExportFormatCard(
              icon: Icons.description_outlined,
              title: 'Fichier CSV',
              subtitle: 'Pour transférer vos transactions',
              format: 'CSV',
              isLoading: _exporting == 'CSV',
              onTap: () => _export('CSV', _exportCsv),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFD8E1ED)),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFF2563EB),
                    size: 22,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Les trois formats contiennent toutes les opérations '
                      'enregistrées. Le PDF peut être partagé ; pour Excel et '
                      'CSV, vous choisissez où enregistrer le fichier. Dans ces '
                      'deux formats, les sorties d’argent sont négatives.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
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

class _ExportFormatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String format;
  final VoidCallback? onTap;
  final bool isLoading;

  const _ExportFormatCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.format,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD8E1ED)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.025),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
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
            if (isLoading)
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  format,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
