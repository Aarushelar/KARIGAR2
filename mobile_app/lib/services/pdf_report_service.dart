import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/app_models.dart';

class PdfReportService {
  static final PdfReportService instance = PdfReportService._init();
  PdfReportService._init();

  Future<Uint8List> generateSiteReport({
    required SiteModel site,
    required String period, // Daily, Weekly, Monthly
    required List<LabourAttendanceModel> labours,
    required List<MaterialModel> materials,
    required List<ExpenseModel> expenses,
    required List<ProgressUpdateModel> progressUpdates,
  }) async {
    final pdf = pw.Document();

    final dateFormat = DateFormat('dd MMM yyyy');
    final todayStr = dateFormat.format(DateTime.now());

    final totalLabourWorkers = labours.fold(0, (sum, l) => sum + l.count);
    final totalLabourCost = labours.fold(0.0, (sum, l) => sum + (l.count * l.wageRate));
    final totalMaterialCost = materials.fold(0.0, (sum, m) => sum + m.cost);
    final totalExpenseCost = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final totalSpend = totalLabourCost + totalMaterialCost + totalExpenseCost;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('SITE MANAGER', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                    pw.Text('Construction Site Progress & Spend Report', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: pw.BoxDecoration(color: PdfColors.blue100, borderRadius: pw.BorderRadius.circular(4)),
                      child: pw.Text('$period Report', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text('Date: $todayStr', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                  ],
                ),
              ],
            ),
            pw.Divider(thickness: 1.5, color: PdfColors.blue900),
            pw.SizedBox(height: 12),

            // Site Info Box
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(site.name, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                      pw.SizedBox(height: 2),
                      pw.Text(site.address, style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                      pw.Text('Project Type: ${site.type.toUpperCase()}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text('Total Budget: ₹${site.budget.toStringAsFixed(0)}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                      pw.Text('Current Progress: ${site.progressPercentage}%', style: const pw.TextStyle(fontSize: 10, color: PdfColors.green800)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Spend Summary Cards
            pw.Text('FINANCIAL SUMMARY', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
            pw.SizedBox(height: 6),
            pw.Row(
              children: [
                _buildSummaryBox('Labour Spend', '₹${totalLabourCost.toStringAsFixed(0)}', '$totalLabourWorkers workers'),
                pw.SizedBox(width: 8),
                _buildSummaryBox('Material Spend', '₹${totalMaterialCost.toStringAsFixed(0)}', '${materials.length} deliveries'),
                pw.SizedBox(width: 8),
                _buildSummaryBox('Other Expenses', '₹${totalExpenseCost.toStringAsFixed(0)}', '${expenses.length} entries'),
                pw.SizedBox(width: 8),
                _buildSummaryBox('Total Period Spend', '₹${totalSpend.toStringAsFixed(0)}', 'Overall', highlight: true),
              ],
            ),
            pw.SizedBox(height: 18),

            // Labour Attendance Table
            pw.Text('LABOUR ATTENDANCE', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Trade', 'Count', 'Daily Rate', 'Total Wages'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              data: labours.map((l) => [
                l.date,
                l.trade.toUpperCase(),
                l.count.toString(),
                '₹${l.wageRate.toStringAsFixed(0)}',
                '₹${(l.count * l.wageRate).toStringAsFixed(0)}',
              ]).toList(),
            ),
            pw.SizedBox(height: 18),

            // Materials Ledger Table
            pw.Text('MATERIALS LOG', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Item', 'Quantity', 'Action', 'Supplier', 'Cost'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              data: materials.map((m) => [
                m.date,
                m.item.toUpperCase(),
                '${m.quantity} ${m.unit}',
                m.action.toUpperCase(),
                m.supplier.isNotEmpty ? m.supplier : 'Local',
                '₹${m.cost.toStringAsFixed(0)}',
              ]).toList(),
            ),
            pw.SizedBox(height: 18),

            // Expenses Table
            pw.Text('PETTY EXPENSES', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
            pw.SizedBox(height: 6),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Category', 'Payee / Description', 'Amount'],
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              data: expenses.map((e) => [
                e.date,
                e.category.toUpperCase(),
                '${e.payee} (${e.description})',
                '₹${e.amount.toStringAsFixed(0)}',
              ]).toList(),
            ),
            pw.SizedBox(height: 24),

            // Signatures block
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Container(width: 150, height: 1, color: PdfColors.grey600),
                    pw.SizedBox(height: 4),
                    pw.Text('Site Supervisor Signature', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Container(width: 150, height: 1, color: PdfColors.grey600),
                    pw.SizedBox(height: 4),
                    pw.Text('Contractor Approval Signature', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800)),
                  ],
                ),
              ],
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }

  pw.Widget _buildSummaryBox(String label, String value, String subtext, {bool highlight = false}) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        decoration: pw.BoxDecoration(
          color: highlight ? PdfColors.blue50 : PdfColors.grey100,
          borderRadius: pw.BorderRadius.circular(4),
          border: pw.Border.all(color: highlight ? PdfColors.blue800 : PdfColors.grey300),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
            pw.SizedBox(height: 2),
            pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: highlight ? PdfColors.blue900 : PdfColors.black)),
            pw.SizedBox(height: 2),
            pw.Text(subtext, style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
          ],
        ),
      ),
    );
  }

  Future<void> previewOrSharePdf({
    required SiteModel site,
    required String period,
    required List<LabourAttendanceModel> labours,
    required List<MaterialModel> materials,
    required List<ExpenseModel> expenses,
    required List<ProgressUpdateModel> progressUpdates,
  }) async {
    final pdfBytes = await generateSiteReport(
      site: site,
      period: period,
      labours: labours,
      materials: materials,
      expenses: expenses,
      progressUpdates: progressUpdates,
    );

    await Printing.sharePdf(
      bytes: pdfBytes,
      filename: '${site.name.replaceAll(' ', '_')}_${period}_Report.pdf',
    );
  }
}
