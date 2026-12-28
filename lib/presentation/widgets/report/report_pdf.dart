import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../config/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/report_model.dart';

/// Shows the financial report as A4 pages to print, save or share.
///
/// Like the receipts, the pages are drawn by Flutter and placed in the PDF
/// as images, because the PDF library can't lay out Malayalam pooja names.
Future<void> showReportPdf(
  BuildContext context, {
  required FinancialReport report,
  required ReportRange range,
  required String templeName,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ReportPdfDialog(
      fileName: range.fileName,
      pages: paginateReport(
        reportBlocks(report, range: range, templeName: templeName),
      ),
    ),
  );
}

// A4 at 72 dpi.
const _pageWidth = 595.0;
const _pageHeight = 842.0;
const _margin = 36.0;
const _contentHeight = _pageHeight - 2 * _margin - 20; // 20: page number

/// A strip of the report with a known height, so pages can be filled
/// without measuring.
class ReportBlock {
  final double height;
  final Widget child;

  /// Keep with the next block: headings never end a page.
  final bool keepWithNext;

  const ReportBlock(this.height, this.child, {this.keepWithNext = false});
}

/// Fills pages from top to bottom, moving headings along with the row
/// that follows them.
List<List<ReportBlock>> paginateReport(List<ReportBlock> blocks) {
  final pages = <List<ReportBlock>>[[]];
  var used = 0.0;
  var i = 0;
  while (i < blocks.length) {
    var end = i;
    while (blocks[end].keepWithNext && end < blocks.length - 1) {
      end++;
    }
    final group = blocks.sublist(i, end + 1);
    final height = group.fold<double>(0, (sum, b) => sum + b.height);
    if (used + height > _contentHeight && pages.last.isNotEmpty) {
      pages.add([]);
      used = 0;
    }
    pages.last.addAll(group);
    used += height;
    i = end + 1;
  }
  return pages;
}

const _ink = Color(0xFF111111);
const _muted = Color(0xFF555555);

List<ReportBlock> reportBlocks(
  FinancialReport report, {
  required ReportRange range,
  required String templeName,
}) {
  TextStyle style(double size, {bool bold = false, Color color = _ink}) =>
      TextStyle(
        fontSize: size,
        height: 1.2,
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      );

  ReportBlock centred(String text, double height, TextStyle s) => ReportBlock(
        height,
        Center(
          child: Text(text, style: s, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        keepWithNext: true,
      );

  ReportBlock summary(String label, double amount, Color color) => ReportBlock(
        22,
        Row(
          children: [
            Expanded(child: Text(label, style: style(12))),
            Text(
              Formatters.currency(amount),
              style: style(12, bold: true, color: color),
            ),
          ],
        ),
      );

  ReportBlock tableRow(
    List<String> cells, {
    bool bold = false,
    bool header = false,
  }) {
    Widget cell(String text, {bool right = false}) => Text(
          text,
          style: style(9.5, bold: bold, color: header ? _muted : _ink),
          textAlign: right ? TextAlign.right : TextAlign.left,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
    return ReportBlock(
      18,
      Container(
        decoration: BoxDecoration(
          color: bold ? const Color(0xFFF3F4F6) : null,
          border: const Border(bottom: BorderSide(color: Color(0xFFDDDDDD))),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            // Booking numbers and names shrink to fit instead of being cut.
            Expanded(
              flex: 5,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: cell(cells[0]),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(flex: 4, child: cell(cells[1])),
            for (final amount in cells.skip(2))
              SizedBox(
                width: 74,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: cell(amount, right: true),
                ),
              ),
          ],
        ),
      ),
      keepWithNext: header,
    );
  }

  List<ReportBlock> table(ReportSection s) {
    List<String> amounts(double total, double? paid, double? pending) => [
          Formatters.currency(total),
          if (s.hasPaid) ...[
            Formatters.currency(paid ?? 0),
            Formatters.currency(pending ?? 0),
          ],
        ];
    return [
      ReportBlock(
        30,
        Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              '${s.title} (${s.count})',
              style: style(11.5, bold: true),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        keepWithNext: true,
      ),
      tableRow(
        ['Name', 'Details', 'Amount', if (s.hasPaid) ...['Paid', 'Pending']],
        bold: true,
        header: true,
      ),
      for (final line in s.lines)
        tableRow(
          [line.name, line.details, ...amounts(line.amount, line.paid, line.pending)],
        ),
      tableRow(
        ['Total', '', ...amounts(s.total, s.paid, s.pending)],
        bold: true,
      ),
    ];
  }

  List<ReportBlock> group(
    String title,
    double? amount,
    List<ReportSection> sections,
  ) =>
      [
        if (sections.isNotEmpty)
          ReportBlock(
            36,
            Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                amount == null ? title : '$title (${Formatters.currency(amount)})',
                style: style(15, bold: true, color: AppColors.primaryDark),
              ),
            ),
            keepWithNext: true,
          ),
        for (final s in sections) ...table(s),
      ];

  return [
    centred(templeName, 28, style(19, bold: true)),
    centred('Financial Report', 20, style(13, color: _muted)),
    centred(range.display, 24, style(11, color: _muted)),
    summary('Total Income', report.totalIncome, AppColors.success),
    summary('Total Expenses', report.totalExpenses, AppColors.error),
    summary(
      'Net Balance',
      report.netBalance,
      report.netBalance >= 0 ? AppColors.success : AppColors.error,
    ),
    if (report.receivables > 0)
      summary('Pending Receivables', report.receivables, AppColors.error),
    if (report.payables > 0)
      summary('Pending Payables', report.payables, AppColors.error),
    ...group('Income', report.totalIncome, report.income),
    ...group('Expenses', report.totalExpenses, report.expenses),
    ...group('Pending Amounts', null, [
      ...report.pendingReceivables,
      ...report.pendingPayables,
    ]),
  ];
}

class _ReportPdfDialog extends StatefulWidget {
  final String fileName;
  final List<List<ReportBlock>> pages;

  const _ReportPdfDialog({required this.fileName, required this.pages});

  @override
  State<_ReportPdfDialog> createState() => _ReportPdfDialogState();
}

class _ReportPdfDialogState extends State<_ReportPdfDialog> {
  late final _keys = [for (final _ in widget.pages) GlobalKey()];
  final _printed = DateFormat('dd-MM-yyyy hh:mm a').format(DateTime.now());
  bool _busy = false;

  Future<Uint8List> _buildPdf() async {
    final doc = pw.Document(title: widget.fileName, creator: 'Devadhwani');
    // One page at a time, to keep memory use low on long reports.
    for (final key in _keys) {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.5);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final png = pw.MemoryImage(data!.buffer.asUint8List());
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.copyWith(
            marginLeft: 0,
            marginRight: 0,
            marginTop: 0,
            marginBottom: 0,
          ),
          build: (_) => pw.Center(child: pw.Image(png)),
        ),
      );
    }
    return doc.save();
  }

  Future<void> _run(Future<void> Function(Uint8List pdf) action) async {
    setState(() => _busy = true);
    try {
      await action(await _buildPdf());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not make the PDF: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _page(int index) {
    return RepaintBoundary(
      key: _keys[index],
      child: Container(
        width: _pageWidth,
        height: _pageHeight,
        color: Colors.white,
        padding: const EdgeInsets.all(_margin),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final block in widget.pages[index])
              SizedBox(height: block.height, child: block.child),
            const Spacer(),
            Text(
              'Printed $_printed  •  Page ${index + 1} of ${_keys.length}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9, color: _muted),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('Report PDF', style: AppTextStyles.headline3),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ColoredBox(
                color: AppColors.surfaceVariant,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  // Pages keep their A4 size and are only shown smaller.
                  // The phone's text size must not change them.
                  child: MediaQuery.withNoTextScaling(
                    child: FittedBox(
                      fit: BoxFit.fitWidth,
                      child: Column(
                        children: [
                          for (var i = 0; i < _keys.length; i++) ...[
                            if (i > 0) const SizedBox(height: 16),
                            _page(i),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                                (pdf) => Printing.sharePdf(
                                  bytes: pdf,
                                  filename: '${widget.fileName}.pdf',
                                ),
                              ),
                      child: const Text('Share'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _busy
                          ? null
                          : () => _run(
                                (pdf) => Printing.layoutPdf(
                                  name: widget.fileName,
                                  format: PdfPageFormat.a4,
                                  onLayout: (_) async => pdf,
                                ),
                              ),
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Print / Save PDF'),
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
