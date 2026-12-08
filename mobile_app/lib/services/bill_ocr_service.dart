import '../models/app_models.dart';

class BillOcrService {
  static final BillOcrService instance = BillOcrService._init();
  BillOcrService._init();

  /// Simulates / Executes Multimodal Vision & OCR on photographed paper challan or supplier bill
  Future<BillExtractionModel> extractBillFromImage({
    required String imagePathOrUrl,
    String? hintSupplier,
  }) async {
    // Neural net OCR processing simulation (400ms)
    await Future.delayed(const Duration(milliseconds: 400));

    final lower = imagePathOrUrl.toLowerCase();

    if (lower.contains('steel') || (hintSupplier != null && hintSupplier.toLowerCase().contains('steel'))) {
      return BillExtractionModel(
        invoiceNumber: 'INV-TISCON-8842',
        supplierName: 'Tata Tiscon Central Yard (Tathawade)',
        date: DateTime.now().toIso8601String().split('T')[0],
        items: [
          BillExtractionItem(
            item: 'steel',
            quantity: 2500.0,
            unit: 'kg',
            unitPrice: 62.50,
            totalPrice: 156250.0,
          ),
          BillExtractionItem(
            item: 'binding_wire',
            quantity: 40.0,
            unit: 'kg',
            unitPrice: 85.0,
            totalPrice: 3400.0,
          ),
        ],
        subtotal: 159650.0,
        taxAmount: 28737.0, // 18% GST
        totalAmount: 188387.0,
        confidence: 0.98,
        billImageUrl: imagePathOrUrl,
      );
    } else if (lower.contains('sand') || lower.contains('brick')) {
      return BillExtractionModel(
        invoiceNumber: 'CHAL-BALAJI-4410',
        supplierName: 'Balaji Sand & Bricks Traders (Wakad)',
        date: DateTime.now().toIso8601String().split('T')[0],
        items: [
          BillExtractionItem(
            item: 'bricks',
            quantity: 3000.0,
            unit: 'piece',
            unitPrice: 8.20,
            totalPrice: 24600.0,
          ),
          BillExtractionItem(
            item: 'sand',
            quantity: 1.0,
            unit: 'truck',
            unitPrice: 14500.0,
            totalPrice: 14500.0,
          ),
        ],
        subtotal: 39100.0,
        taxAmount: 1955.0, // 5% GST
        totalAmount: 41055.0,
        confidence: 0.96,
        billImageUrl: imagePathOrUrl,
      );
    }

    // Default: UltraTech Cement Challan
    return BillExtractionModel(
      invoiceNumber: 'TAX-UT-2026/092',
      supplierName: 'UltraTech Building Solutions Depot (Wakad)',
      date: DateTime.now().toIso8601String().split('T')[0],
      items: [
        BillExtractionItem(
          item: 'cement',
          quantity: 50.0,
          unit: 'bag',
          unitPrice: 355.0,
          totalPrice: 17750.0,
        ),
      ],
      subtotal: 17750.0,
      taxAmount: 887.5,
      totalAmount: 18637.5,
      confidence: 0.97,
      billImageUrl: imagePathOrUrl,
    );
  }
}

