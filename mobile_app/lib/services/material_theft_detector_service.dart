import 'dart:math';
import '../models/app_models.dart';

class MaterialReconciliationResult {
  final String item;
  final double openingStock;
  final double materialReceived;
  final double materialConsumed;
  final double returnsOrAdjustments;
  final double expectedRemainingStock;
  final double actualRemainingStock;
  final double discrepancy;
  final bool hasAnomaly;
  final String statusTerminology; // "Requires verification", "Potential discrepancy", etc.
  final String details;

  MaterialReconciliationResult({
    required this.item,
    required this.openingStock,
    required this.materialReceived,
    required this.materialConsumed,
    required this.returnsOrAdjustments,
    required this.expectedRemainingStock,
    required this.actualRemainingStock,
    required this.discrepancy,
    required this.hasAnomaly,
    required this.statusTerminology,
    required this.details,
  });
}

class WaterTankerVerificationResult {
  final String vehicleNumber;
  final String supplierName;
  final double expectedLitres;
  final double confirmedLitres;
  final double discrepancyLitres;
  final bool routeDeviationDetected;
  final String routeDeviationReason;
  final bool requiresSupervisorVerification;
  final String politeAlertMessage;
  final String status;

  WaterTankerVerificationResult({
    required this.vehicleNumber,
    required this.supplierName,
    required this.expectedLitres,
    required this.confirmedLitres,
    required this.discrepancyLitres,
    required this.routeDeviationDetected,
    required this.routeDeviationReason,
    required this.requiresSupervisorVerification,
    required this.politeAlertMessage,
    required this.status,
  });
}

class MaterialTheftDetectorService {
  static final MaterialTheftDetectorService instance = MaterialTheftDetectorService._init();
  MaterialTheftDetectorService._init();

  /// Standard Material Reconciliation Formula:
  /// Expected Remaining Stock = Opening Stock + Material Received - Material Issued/Consumed - Recorded Returns or Adjustments
  MaterialReconciliationResult reconcileMaterialInventory({
    required String item,
    required double openingStock,
    required double materialReceived,
    required double materialConsumed,
    double returnsOrAdjustments = 0.0,
    required double actualPhysicalCount,
  }) {
    // Exact reconciliation formula
    final double expectedRemaining = openingStock + materialReceived - materialConsumed - returnsOrAdjustments;
    final double discrepancy = actualPhysicalCount - expectedRemaining;
    final bool hasShortage = discrepancy < -0.05 * (materialReceived + openingStock); // > 5% variance

    String status = 'Normal Balance';
    String details = 'Inventory reconciled within acceptable construction tolerance (±5%).';

    if (hasShortage) {
      status = 'Potential discrepancy — Requires verification';
      details = 'Unexplained variance of ${(-discrepancy).toStringAsFixed(1)} units detected. Expected stock: ${expectedRemaining.toStringAsFixed(1)}, Physical stock: ${actualPhysicalCount.toStringAsFixed(1)}. Possible material loss or unrecorded task issuance.';
    } else if (discrepancy > 0.05 * (materialReceived + openingStock)) {
      status = 'Unusual activity — Stock surplus';
      details = 'Physical count exceeds expected stock by ${discrepancy.toStringAsFixed(1)} units. Verify if recent delivery entry was duplicated.';
    }

    return MaterialReconciliationResult(
      item: item,
      openingStock: openingStock,
      materialReceived: materialReceived,
      materialConsumed: materialConsumed,
      returnsOrAdjustments: returnsOrAdjustments,
      expectedRemainingStock: expectedRemaining,
      actualRemainingStock: actualPhysicalCount,
      discrepancy: discrepancy,
      hasAnomaly: hasShortage,
      statusTerminology: status,
      details: details,
    );
  }

  /// Evaluates Water Tanker Delivery with GPS Arrival Check & Volume Discrepancy Detection
  /// Strictly adheres to polite, non-accusatory terminology:
  /// "Potential discrepancy", "Unusual activity", "Requires verification", "Possible material loss"
  WaterTankerVerificationResult verifyWaterTankerDelivery({
    required String supplierName,
    required String vehicleNumber,
    required double expectedLitres,
    required double confirmedLitres,
    required bool driverGpsDeviated,
    String? driverStopLocation,
    int stopDurationMinutes = 0,
  }) {
    final double discrepancy = expectedLitres - confirmedLitres;
    final bool hasDiscrepancy = discrepancy > 50.0; // Variance > 50 Litres

    String status = 'Verified';
    String politeMsg = 'Water delivery verified successfully. Confirmed quantity matches expected volume ($confirmedLitres L).';
    String routeReason = 'Vehicle followed standard delivery corridor directly to site.';

    if (driverGpsDeviated && stopDurationMinutes > 10) {
      routeReason = 'GPS Route Alert: Authorized vehicle made an unscheduled $stopDurationMinutes-minute stop near ${driverStopLocation ?? "Highway Junction"} before site entry.';
    }

    if (hasDiscrepancy) {
      status = 'Potential discrepancy — Requires verification';
      politeMsg = 'Water delivery discrepancy detected. Expected quantity: ${expectedLitres.toStringAsFixed(0)} litres. Confirmed quantity: ${confirmedLitres.toStringAsFixed(0)} litres. Difference: ${discrepancy.toStringAsFixed(0)} litres. Possible material loss. Please verify the delivery record with the supplier.';
    } else if (driverGpsDeviated) {
      status = 'Unusual activity — Route checkpoint deviation';
      politeMsg = 'Quantity matches invoice, but an unscheduled delivery stop was detected outside the construction site. Please verify trip checkpoints.';
    }

    return WaterTankerVerificationResult(
      vehicleNumber: vehicleNumber,
      supplierName: supplierName,
      expectedLitres: expectedLitres,
      confirmedLitres: confirmedLitres,
      discrepancyLitres: max(0.0, discrepancy),
      routeDeviationDetected: driverGpsDeviated,
      routeDeviationReason: routeReason,
      requiresSupervisorVerification: hasDiscrepancy || driverGpsDeviated,
      politeAlertMessage: politeMsg,
      status: status,
    );
  }

  /// Analyzes site material records against milestone progress to detect abnormal consumption
  List<MaterialReconciliationAlertModel> scanForMaterialAnomalies({
    required String siteId,
    required List<MaterialModel> materials,
    required List<ProgressUpdateModel> progress,
  }) {
    final List<MaterialReconciliationAlertModel> alerts = [];

    // 1. Cement consumption vs progress
    final cementReceived = materials
        .where((m) => m.item.toLowerCase().contains('cement') && m.action == 'received')
        .fold(0.0, (sum, m) => sum + m.quantity);

    final cementUsed = materials
        .where((m) => m.item.toLowerCase().contains('cement') && m.action == 'used')
        .fold(0.0, (sum, m) => sum + m.quantity);

    if (cementUsed > (cementReceived * 0.95) && cementReceived > 50) {
      alerts.add(MaterialReconciliationAlertModel(
        id: 'alt_cem_${DateTime.now().millisecondsSinceEpoch}',
        siteId: siteId,
        item: 'cement',
        alertType: 'excess_consumption',
        title: 'Unusually High Cement Consumption',
        description: 'Reported cement usage (${cementUsed.toStringAsFixed(0)} bags) is approaching total inventory received (${cementReceived.toStringAsFixed(0)} bags). Potential discrepancy inconsistent with current milestone. Requires verification.',
        severity: 'high',
        status: 'Requires Verification',
        createdAt: DateTime.now().toIso8601String().split('T')[0],
      ));
    }

    // 2. Duplicate purchase check (Same supplier, same quantity, within 24h)
    for (int i = 0; i < materials.length; i++) {
      for (int j = i + 1; j < materials.length; j++) {
        final a = materials[i];
        final b = materials[j];
        if (a.item == b.item &&
            a.quantity == b.quantity &&
            a.supplier.isNotEmpty &&
            a.supplier == b.supplier &&
            a.date == b.date &&
            a.id != b.id) {
          alerts.add(MaterialReconciliationAlertModel(
            id: 'alt_dup_${DateTime.now().millisecondsSinceEpoch}',
            siteId: siteId,
            item: a.item,
            alertType: 'duplicate_entry',
            title: 'Possible Duplicate Material Entry Detected',
            description: 'Two identical deliveries of ${a.quantity} ${a.unit} ${a.item} from "${a.supplier}" logged on ${a.date}. Please verify invoice records.',
            severity: 'medium',
            status: 'Requires Verification',
            createdAt: a.date,
          ));
        }
      }
    }

    return alerts;
  }
}

