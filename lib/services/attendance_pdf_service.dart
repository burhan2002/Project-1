import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'attendance_service.dart';
import 'download_service.dart';

class AttendancePdfService {
  static Future<void> generateAndShare({
    required String classroomName,
    required String classCode,
    required List<AttendanceStudentRow> students,
    required List<AttendanceSession> sessions,
    required Map<String, Map<String, bool>> entries,
    required List<AttendanceStudentSummary> summaries,
  }) async {
    final pdf = pw.Document();

    final summaryMap = {for (final s in summaries) s.userId: s};

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          theme: pw.ThemeData.withFont(
            base: await PdfGoogleFonts.notoSansRegular(),
            bold: await PdfGoogleFonts.notoSansBold(),
          ),
        ),
        header: (ctx) => _buildHeader(classroomName, classCode),
        footer: (ctx) => _buildFooter(ctx),
        build: (ctx) => [
          pw.SizedBox(height: 12),
          _buildAttendanceTable(students, sessions, entries, summaryMap),
          pw.SizedBox(height: 20),
          _buildSummaryTable(students, summaryMap),
        ],
      ),
    );

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: 'attendance_${classCode}_${_today()}.pdf',
    );
  }

  static Future<String?> generateAndDownload({
    required String classroomName,
    required String classCode,
    required List<AttendanceStudentRow> students,
    required List<AttendanceSession> sessions,
    required Map<String, Map<String, bool>> entries,
    required List<AttendanceStudentSummary> summaries,
  }) async {
    final pdf = pw.Document();
    final summaryMap = {for (final s in summaries) s.userId: s};

    pdf.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: const pw.EdgeInsets.all(24),
          theme: pw.ThemeData.withFont(
            base: await PdfGoogleFonts.notoSansRegular(),
            bold: await PdfGoogleFonts.notoSansBold(),
          ),
        ),
        header: (ctx) => _buildHeader(classroomName, classCode),
        footer: (ctx) => _buildFooter(ctx),
        build: (ctx) => [
          pw.SizedBox(height: 12),
          _buildAttendanceTable(students, sessions, entries, summaryMap),
          pw.SizedBox(height: 20),
          _buildSummaryTable(students, summaryMap),
        ],
      ),
    );

    final bytes = await pdf.save();
    final fileName = 'attendance_${classCode}_${_today()}.pdf';

    final path = await DownloadService.saveBytes(
      bytes: bytes,
      fileName: fileName,
      openAfterDownload: true,
    );

    if (kIsWeb || path == null) {
      await Printing.sharePdf(bytes: bytes, filename: fileName);
      return 'Downloads';
    }

    return path;
  }

  static pw.Widget _buildHeader(String classroomName, String classCode) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'LEARNSPHERE',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromHex('#667eea'),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  classroomName,
                  style: pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
                ),
                pw.Text(
                  'Code: $classCode',
                  style: pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                ),
              ],
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'Attendance Sheet',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Generated: ${_today()}',
                  style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 6),
        pw.Divider(color: PdfColor.fromHex('#667eea'), thickness: 1.5),
      ],
    );
  }

  static pw.Widget _buildFooter(pw.Context ctx) {
    return pw.Column(
      children: [
        pw.Divider(color: PdfColors.grey400, thickness: 0.5),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'LEARNSPHERE — Confidential',
              style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
            ),
            pw.Text(
              'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 8, color: PdfColors.grey500),
            ),
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildAttendanceTable(
    List<AttendanceStudentRow> students,
    List<AttendanceSession> sessions,
    Map<String, Map<String, bool>> entries,
    Map<String, AttendanceStudentSummary> summaryMap,
  ) {
    const headerColor = PdfColor.fromInt(0xFF667eea);
    const presentColor = PdfColor.fromInt(0xFF11998e);
    const absentColor = PdfColor.fromInt(0xFFe53935);
    const altRow = PdfColor.fromInt(0xFFF5F5F5);

    final dateCols = sessions.length;
    final colWidths = <pw.TableColumnWidth>[
      const pw.FixedColumnWidth(28),
      const pw.FixedColumnWidth(80),
      ...List.generate(dateCols, (_) => const pw.FixedColumnWidth(36)),
      const pw.FixedColumnWidth(42),
    ];

    final headerCells = <pw.Widget>[
      _cell('SL', bold: true, bg: headerColor, textColor: PdfColors.white),
      _cell(
        'Student ID',
        bold: true,
        bg: headerColor,
        textColor: PdfColors.white,
      ),
      ...sessions.map(
        (s) => _cell(
          '${s.date.day}/${s.date.month}',
          bold: true,
          bg: headerColor,
          textColor: PdfColors.white,
          fontSize: 7,
        ),
      ),
      _cell('%', bold: true, bg: headerColor, textColor: PdfColors.white),
    ];

    final dataRows = <pw.TableRow>[];
    for (var i = 0; i < students.length; i++) {
      final student = students[i];
      final rowEntries = entries[student.userId] ?? {};
      final summary = summaryMap[student.userId];
      final percent = summary?.presentPercent ?? 0.0;
      final isEven = i % 2 == 0;
      final bg = isEven ? PdfColors.white : altRow;

      final cells = <pw.Widget>[
        _cell('${i + 1}', bg: bg),
        _cell(
          student.studentId.isNotEmpty ? student.studentId : '—',
          bg: bg,
          align: pw.Alignment.centerLeft,
          padLeft: 4,
        ),
        ...sessions.map((s) {
          final present = rowEntries[s.id];
          if (present == null) {
            return _cell(
              '—',
              bg: bg,
              fontSize: 8,
              textColor: PdfColors.grey500,
            );
          }
          const presentBg = PdfColor.fromInt(0xFFD6F5EE);
          const absentBg = PdfColor.fromInt(0xFFFFDEDE);
          return _cell(
            present ? 'P' : 'A',
            bg: present ? presentBg : absentBg,
            textColor: present ? presentColor : absentColor,
            bold: true,
            fontSize: 8,
          );
        }),
        _cell(
          '${percent.toStringAsFixed(0)}%',
          bold: true,
          bg: bg,
          textColor: percent >= 75
              ? presentColor
              : percent >= 50
              ? const PdfColor.fromInt(0xFFf7971e)
              : absentColor,
        ),
      ];

      dataRows.add(pw.TableRow(children: cells));
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Session-wise Attendance',
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#667eea'),
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Table(
          columnWidths: {
            for (var i = 0; i < colWidths.length; i++) i: colWidths[i],
          },
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          children: [
            pw.TableRow(children: headerCells),
            ...dataRows,
          ],
        ),
      ],
    );
  }

  static pw.Widget _buildSummaryTable(
    List<AttendanceStudentRow> students,
    Map<String, AttendanceStudentSummary> summaryMap,
  ) {
    const headerColor = PdfColor.fromInt(0xFF764ba2);
    const altRow = PdfColor.fromInt(0xFFF5F5F5);
    const presentColor = PdfColor.fromInt(0xFF11998e);
    const absentColor = PdfColor.fromInt(0xFFe53935);
    const warnColor = PdfColor.fromInt(0xFFf7971e);

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Attendance Summary',
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: PdfColor.fromHex('#764ba2'),
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Table(
          columnWidths: {
            0: const pw.FixedColumnWidth(28),
            1: const pw.FixedColumnWidth(90),
            2: const pw.FlexColumnWidth(),
            3: const pw.FixedColumnWidth(70),
            4: const pw.FixedColumnWidth(70),
            5: const pw.FixedColumnWidth(70),
            6: const pw.FixedColumnWidth(60),
            7: const pw.FixedColumnWidth(80),
          },
          border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          children: [
            pw.TableRow(
              children: [
                _cell(
                  'SL',
                  bold: true,
                  bg: headerColor,
                  textColor: PdfColors.white,
                ),
                _cell(
                  'Student ID',
                  bold: true,
                  bg: headerColor,
                  textColor: PdfColors.white,
                ),
                _cell(
                  'Email',
                  bold: true,
                  bg: headerColor,
                  textColor: PdfColors.white,
                ),
                _cell(
                  'Classes',
                  bold: true,
                  bg: headerColor,
                  textColor: PdfColors.white,
                ),
                _cell(
                  'Present',
                  bold: true,
                  bg: headerColor,
                  textColor: PdfColors.white,
                ),
                _cell(
                  'Absent',
                  bold: true,
                  bg: headerColor,
                  textColor: PdfColors.white,
                ),
                _cell(
                  '%',
                  bold: true,
                  bg: headerColor,
                  textColor: PdfColors.white,
                ),
                _cell(
                  'Status',
                  bold: true,
                  bg: headerColor,
                  textColor: PdfColors.white,
                ),
              ],
            ),
            for (var i = 0; i < students.length; i++)
              () {
                final s = students[i];
                final sum = summaryMap[s.userId];
                final total = sum?.totalClasses ?? 0;
                final present = sum?.totalPresent ?? 0;
                final absent = total - present;
                final pct = sum?.presentPercent ?? 0.0;
                final isEven = i % 2 == 0;
                final bg = isEven ? PdfColors.white : altRow;
                final status = pct >= 75
                    ? 'Good'
                    : pct >= 50
                    ? 'At Risk'
                    : 'Critical';
                final statusColor = pct >= 75
                    ? presentColor
                    : pct >= 50
                    ? warnColor
                    : absentColor;

                return pw.TableRow(
                  children: [
                    _cell('${i + 1}', bg: bg),
                    _cell(s.studentId.isNotEmpty ? s.studentId : '—', bg: bg),
                    _cell(
                      s.email ?? '—',
                      bg: bg,
                      fontSize: 7,
                      align: pw.Alignment.centerLeft,
                      padLeft: 3,
                    ),
                    _cell('$total', bg: bg),
                    _cell(
                      '$present',
                      bg: bg,
                      textColor: presentColor,
                      bold: true,
                    ),
                    _cell(
                      '$absent',
                      bg: bg,
                      textColor: absent > 0 ? absentColor : PdfColors.black,
                    ),
                    _cell(
                      '${pct.toStringAsFixed(1)}%',
                      bg: bg,
                      bold: true,
                      textColor: statusColor,
                    ),
                    _cell(
                      status,
                      bg: bg,
                      textColor: statusColor,
                      bold: true,
                      fontSize: 8,
                    ),
                  ],
                );
              }(),
          ],
        ),
      ],
    );
  }

  static pw.Widget _cell(
    String text, {
    bool bold = false,
    PdfColor bg = PdfColors.white,
    PdfColor textColor = PdfColors.black,
    double fontSize = 9,
    pw.Alignment align = pw.Alignment.center,
    double padLeft = 0,
  }) {
    return pw.Container(
      alignment: align,
      color: bg,
      padding: pw.EdgeInsets.fromLTRB(padLeft == 0 ? 3 : padLeft, 4, 3, 4),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: textColor,
        ),
        textAlign: align == pw.Alignment.centerLeft
            ? pw.TextAlign.left
            : pw.TextAlign.center,
      ),
    );
  }

  static String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}
