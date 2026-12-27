import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

class XlsxSheet {
  final String name;
  final List<String> headers;

  /// Cells can be a [String], an [int], a [DateTime] or null.
  final List<List<Object?>> rows;

  /// Column widths, in characters.
  final List<int> widths;

  const XlsxSheet({
    required this.name,
    required this.headers,
    required this.rows,
    required this.widths,
  });
}

/// Builds a minimal Excel workbook: one bold frozen header row per sheet,
/// real dates and real numbers so that sorting and formulas work.
Uint8List buildXlsx(List<XlsxSheet> sheets) {
  const main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
  const relations =
      'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
  const packageRelations =
      'http://schemas.openxmlformats.org/package/2006/relationships';
  const contentTypes =
      'application/vnd.openxmlformats-officedocument.spreadsheetml';

  final archive = Archive();
  void add(String path, String xml) => archive.addFile(ArchiveFile.bytes(
        path,
        utf8.encode(
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>$xml',
        ),
      ));

  final indexes = [for (var i = 1; i <= sheets.length; i++) i];

  add(
    '[Content_Types].xml',
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="$contentTypes.sheet.main+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="$contentTypes.styles+xml"/>'
        '${indexes.map((i) => '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="$contentTypes.worksheet+xml"/>').join()}'
        '</Types>',
  );
  add(
    '_rels/.rels',
    '<Relationships xmlns="$packageRelations">'
        '<Relationship Id="rId1" Type="$relations/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
  );
  add(
    'xl/workbook.xml',
    '<workbook xmlns="$main" xmlns:r="$relations"><sheets>'
        '${indexes.map((i) => '<sheet name="${_escape(sheets[i - 1].name)}" sheetId="$i" r:id="rId$i"/>').join()}'
        '</sheets></workbook>',
  );
  add(
    'xl/_rels/workbook.xml.rels',
    '<Relationships xmlns="$packageRelations">'
        '${indexes.map((i) => '<Relationship Id="rId$i" Type="$relations/worksheet" Target="worksheets/sheet$i.xml"/>').join()}'
        '<Relationship Id="rId${sheets.length + 1}" Type="$relations/styles" Target="styles.xml"/>'
        '</Relationships>',
  );
  // Cell styles: 0 text, 1 header, 2 thousands separator, 3 date.
  add(
    'xl/styles.xml',
    '<styleSheet xmlns="$main">'
        '<numFmts count="1"><numFmt numFmtId="164" formatCode="dd/mm/yyyy"/></numFmts>'
        '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
        '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="2"><fill><patternFill patternType="none"/></fill>'
        '<fill><patternFill patternType="gray125"/></fill></fills>'
        '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
        '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
        '<cellXfs count="4">'
        '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
        '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
        '<xf numFmtId="3" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
        '<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
        '</cellXfs></styleSheet>',
  );
  for (final i in indexes) {
    add('xl/worksheets/sheet$i.xml', _sheetXml(sheets[i - 1], main));
  }

  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

String _sheetXml(XlsxSheet sheet, String namespace) {
  final buffer = StringBuffer('<worksheet xmlns="$namespace">')
    ..write('<sheetViews><sheetView workbookViewId="0">')
    ..write('<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>')
    ..write('</sheetView></sheetViews><cols>');
  for (var i = 0; i < sheet.widths.length; i++) {
    buffer.write(
      '<col min="${i + 1}" max="${i + 1}" width="${sheet.widths[i]}" customWidth="1"/>',
    );
  }
  buffer.write('</cols><sheetData>');
  _writeRow(buffer, 1, sheet.headers, header: true);
  for (var i = 0; i < sheet.rows.length; i++) {
    _writeRow(buffer, i + 2, sheet.rows[i]);
  }
  buffer.write('</sheetData></worksheet>');
  return buffer.toString();
}

void _writeRow(
  StringBuffer buffer,
  int number,
  List<Object?> cells, {
  bool header = false,
}) {
  buffer.write('<row r="$number">');
  for (var i = 0; i < cells.length; i++) {
    // No sheet of this app comes close to 26 columns.
    final reference = '${String.fromCharCode(65 + i)}$number';
    switch (cells[i]) {
      case null:
        break;
      case final int value:
        buffer.write('<c r="$reference" s="2"><v>$value</v></c>');
      case final DateTime value:
        // Excel counts days from 1899-12-30. UTC avoids daylight saving gaps.
        final days = DateTime.utc(value.year, value.month, value.day)
            .difference(DateTime.utc(1899, 12, 30))
            .inDays;
        buffer.write('<c r="$reference" s="3"><v>$days</v></c>');
      case final value:
        buffer.write(
          '<c r="$reference" t="inlineStr" s="${header ? 1 : 0}"><is>'
          '<t xml:space="preserve">${_escape('$value')}</t></is></c>',
        );
    }
  }
  buffer.write('</row>');
}

String _escape(String value) => value
    // Control characters are forbidden in XML and would corrupt the file.
    .replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
