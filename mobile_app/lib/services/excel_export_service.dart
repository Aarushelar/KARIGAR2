import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/app_models.dart';

class ExcelExportService {
  static final ExcelExportService instance = ExcelExportService._init();
  ExcelExportService._init();

  String _sanitizeCsvField(String field) {
    if (field.contains(',') || field.contains('"') || field.contains('\n')) {
      return '"${field.replaceAll('"', '""')}"';
    }
    return field;
  }

  /// Exports comprehensive multi-section Master Sheet in Excel-compatible CSV format with UTF-8 BOM
  Future<String> exportAndShareFullSiteExcel({
    required SiteModel site,
    required List<MaterialModel> materials,
    List<LabourAttendanceModel> labours = const [],
    List<ExpenseModel> expenses = const [],
    List<SiteStageModel> stages = const [],
    List<PaymentModel> payments = const [],
  }) async {
    final buffer = StringBuffer();
    // Prepend UTF-8 BOM so Excel opens with proper UTF-8 character encoding automatically
    buffer.write('\uFEFF');

    final dateStr = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    final totalMaterialCost = materials.fold(0.0, (s, m) => s + m.cost);
    final totalLabourWorkers = labours.fold(0, (s, l) => s + l.count);
    final totalLabourCost = labours.fold(0.0, (s, l) => s + (l.count * l.wageRate));
    final totalExpenseCost = expenses.fold(0.0, (s, e) => s + e.amount);
    final grandTotalSpend = totalMaterialCost + totalLabourCost + totalExpenseCost;
    final remainingBudget = site.budget - grandTotalSpend;

    // --- 1. PROJECT METADATA HEADER ---
    buffer.writeln('KARIGAR CONSTRUCTION MANAGEMENT - EXECUTIVE MASTER REPORT');
    buffer.writeln('Export Generated On,${_sanitizeCsvField(dateStr)}');
    buffer.writeln('Project Name,${_sanitizeCsvField(site.name)}');
    buffer.writeln('Project Type,${_sanitizeCsvField(site.type.toUpperCase())}');
    buffer.writeln('Site Location,${_sanitizeCsvField(site.address)}');
    buffer.writeln('Approved Budget (₹),${site.budget.toStringAsFixed(2)}');
    buffer.writeln('Overall Milestone Progress,${site.progressPercentage}% Complete');
    buffer.writeln('Target Handover Date,${_sanitizeCsvField(site.targetDate)}');
    buffer.writeln('Total Spend to Date (₹),${grandTotalSpend.toStringAsFixed(2)}');
    buffer.writeln('Remaining Budget Balance (₹),${remainingBudget.toStringAsFixed(2)}');
    buffer.writeln('');

    // --- 2. MATERIALS PROCUREMENT & DELIVERIES ---
    buffer.writeln('--- SECTION 1: MATERIALS PROCUREMENT & USAGE RECORD ---');
    buffer.writeln('Date,Item Name,Quantity,Unit,Unit Rate (₹),Total Cost (₹),Supplier / Depot,Action Status');
    if (materials.isEmpty) {
      buffer.writeln('No materials logged,,,,,0.00,,');
    } else {
      for (final m in materials) {
        final unitRate = m.quantity > 0 ? (m.cost / m.quantity).toStringAsFixed(2) : '0.00';
        buffer.writeln('${m.date},${_sanitizeCsvField(m.item.toUpperCase())},${m.quantity},${m.unit},$unitRate,${m.cost.toStringAsFixed(2)},${_sanitizeCsvField(m.supplier)},${m.action.toUpperCase()}');
      }
    }
    buffer.writeln('TOTAL MATERIAL COST,,,,,$totalMaterialCost,,');
    buffer.writeln('');

    // --- 3. LABOUR ATTENDANCE & WAGES ---
    buffer.writeln('--- SECTION 2: LABOUR ATTENDANCE & WAGES RECORD ---');
    buffer.writeln('Date,Trade Category,Headcount,Daily Wage Rate (₹),Total Day Wages (₹),Status');
    if (labours.isEmpty) {
      buffer.writeln('No labour attendance logged,,,,0.00,');
    } else {
      for (final l in labours) {
        final totalDay = (l.count * l.wageRate).toStringAsFixed(2);
        buffer.writeln('${l.date},${_sanitizeCsvField(l.trade.toUpperCase())},${l.count},${l.wageRate.toStringAsFixed(2)},$totalDay,VERIFIED');
      }
    }
    buffer.writeln('TOTAL LABOUR WAGES,,$totalLabourWorkers Workers,,$totalLabourCost,');
    buffer.writeln('');

    // --- 4. DIRECT SITE EXPENSES & PETTY CASH ---
    buffer.writeln('--- SECTION 3: DIRECT SITE EXPENSES & PETTY CASH ---');
    buffer.writeln('Date,Payee Name,Category,Description / Purpose,Amount (₹)');
    if (expenses.isEmpty) {
      buffer.writeln('No petty cash expenses logged,,,,0.00');
    } else {
      for (final e in expenses) {
        buffer.writeln('${e.date},${_sanitizeCsvField(e.payee)},${_sanitizeCsvField(e.category.toUpperCase())},${_sanitizeCsvField(e.description)},${e.amount.toStringAsFixed(2)}');
      }
    }
    buffer.writeln('TOTAL DIRECT EXPENSES,,,,$totalExpenseCost');
    buffer.writeln('');

    // --- 5. STAGES & ACTIVITIES CHECKLIST ---
    buffer.writeln('--- SECTION 4: PROJECT ACTIVITIES & MILESTONES ---');
    buffer.writeln('Order,Milestone Activity,Weightage (%),Completion (%),Status,Planned Start,Target Date');
    if (stages.isEmpty) {
      buffer.writeln('No stages recorded,,,,,,');
    } else {
      for (final s in stages) {
        buffer.writeln('${s.stageOrder},${_sanitizeCsvField(s.stageName)},${s.weightagePercent}%,${s.completionPercent}%,${s.status.toUpperCase()},${s.plannedStartDate},${s.plannedEndDate}');
      }
    }
    buffer.writeln('');

    // --- 6. PAYMENTS & DUES RECONCILIATION ---
    buffer.writeln('--- SECTION 5: PAYMENTS & BILLING RECONCILIATION ---');
    buffer.writeln('Date,Transaction Type,Party / Client,Description,Amount (₹)');
    if (payments.isEmpty) {
      buffer.writeln('No payments logged,,,,0.00');
    } else {
      for (final p in payments) {
        buffer.writeln('${p.date},${p.type.toUpperCase()},${_sanitizeCsvField(p.party)},${_sanitizeCsvField(p.description)},${p.amount.toStringAsFixed(2)}');
      }
    }
    buffer.writeln('');

    // --- 7. FINAL FINANCIAL SUMMARY ---
    buffer.writeln('--- SECTION 6: EXECUTIVE FINANCIAL SUMMARY ---');
    buffer.writeln('Financial Category,Amount (₹)');
    buffer.writeln('Approved Project Budget,${site.budget.toStringAsFixed(2)}');
    buffer.writeln('Total Materials Expenditure,${totalMaterialCost.toStringAsFixed(2)}');
    buffer.writeln('Total Labour Wages Paid,${totalLabourCost.toStringAsFixed(2)}');
    buffer.writeln('Total Direct Site Expenses,${totalExpenseCost.toStringAsFixed(2)}');
    buffer.writeln('GRAND TOTAL SPEND TO DATE,${grandTotalSpend.toStringAsFixed(2)}');
    buffer.writeln('BALANCE BUDGET REMAINING,${remainingBudget.toStringAsFixed(2)}');
    final burnRate = site.budget > 0 ? ((grandTotalSpend / site.budget) * 100).toStringAsFixed(1) : '0.0';
    buffer.writeln('Budget Burn Rate,$burnRate%');

    // Write file to device
    final tempDir = await getApplicationDocumentsDirectory();
    final cleanSiteName = site.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final filePath = '${tempDir.path}/${cleanSiteName}_Master_Sheet.csv';
    final file = File(filePath);
    await file.writeAsString(buffer.toString());

    // Share / Open via system share sheet
    await Share.shareXFiles(
      [XFile(filePath)],
      text: '📊 Karigar Excel Master Sheet for ${site.name}',
      subject: 'Karigar Excel Sheet - ${site.name}',
    );

    return filePath;
  }

  /// Exports Material-specific Excel sheet
  Future<String> exportMaterialsExcel({
    required SiteModel site,
    required List<MaterialModel> materials,
    List<LabourAttendanceModel> labours = const [],
  }) async {
    final buffer = StringBuffer();
    buffer.write('\uFEFF'); // UTF-8 BOM
    buffer.writeln('KARIGAR MATERIALS PROCUREMENT LEDGER - ${site.name.toUpperCase()}');
    buffer.writeln('Export Date,${DateFormat("yyyy-MM-dd").format(DateTime.now())}');
    buffer.writeln('');
    buffer.writeln('Date,Material Item,Quantity,Unit,Unit Rate (₹),Total Cost (₹),Supplier,Status');
    double total = 0.0;
    for (final m in materials) {
      final unitRate = m.quantity > 0 ? (m.cost / m.quantity).toStringAsFixed(2) : '0.00';
      buffer.writeln('${m.date},${_sanitizeCsvField(m.item.toUpperCase())},${m.quantity},${m.unit},$unitRate,${m.cost.toStringAsFixed(2)},${_sanitizeCsvField(m.supplier)},${m.action.toUpperCase()}');
      total += m.cost;
    }
    buffer.writeln('TOTAL MATERIAL COST,,,,,$total,,');

    if (labours.isNotEmpty) {
      buffer.writeln('');
      buffer.writeln('--- LABOUR ATTENDANCE ROSTER ---');
      buffer.writeln('Date,Trade / Skill,Worker Count,Daily Wage Rate (₹),Total Wage Payout (₹)');
      double labTotal = 0.0;
      for (final l in labours) {
        final payout = l.count * l.wageRate;
        buffer.writeln('${l.date},${_sanitizeCsvField(l.trade.toUpperCase())},${l.count},${l.wageRate.toStringAsFixed(2)},${payout.toStringAsFixed(2)}');
        labTotal += payout;
      }
      buffer.writeln('TOTAL LABOUR PAYOUT,,,,$labTotal');
    }

    final tempDir = await getApplicationDocumentsDirectory();
    final cleanSiteName = site.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final filePath = '${tempDir.path}/${cleanSiteName}_Materials.csv';
    final file = File(filePath);
    await file.writeAsString(buffer.toString());

    await Share.shareXFiles(
      [XFile(filePath)],
      text: '📊 Materials Excel Sheet for ${site.name} (Total: ₹${total.toStringAsFixed(0)})',
      subject: 'Materials Excel Sheet - ${site.name}',
    );
    return filePath;
  }
}
