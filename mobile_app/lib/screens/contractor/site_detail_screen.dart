import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../../services/native_device_service.dart';
import '../../services/pdf_report_service.dart';
import '../../services/excel_export_service.dart';
import '../ai/voice_ai_assistant_screen.dart';

class SiteDetailScreen extends StatefulWidget {
  final SiteModel site;

  const SiteDetailScreen({super.key, required this.site});

  @override
  State<SiteDetailScreen> createState() => _SiteDetailScreenState();
}

class _SiteDetailScreenState extends State<SiteDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedReportPeriod = 'Daily';

  final List<Map<String, dynamic>> _documents = [
    {
      'name': 'Architectural Plan - Ground Floor Rev 3.dwg',
      'type': 'Blueprint',
      'size': '4.8 MB',
      'date': 'Today, 10:30 AM',
      'icon': Icons.architecture,
    },
    {
      'name': 'Structural Column & Beam Details.pdf',
      'type': 'Structural Drawing',
      'size': '3.2 MB',
      'date': 'Yesterday',
      'icon': Icons.picture_as_pdf,
    },
    {
      'name': 'UltraTech Cement Challan #9823.jpg',
      'type': 'Material Challan',
      'size': '1.8 MB',
      'date': 'Today, 02:15 PM',
      'icon': Icons.receipt_long,
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).selectSite(widget.site);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _uploadDocument() async {
    final filePath = await NativeDeviceService.instance.pickFile();
    if (filePath != null && mounted) {
      final fileName = filePath.split(Platform.pathSeparator).last;
      setState(() {
        _documents.insert(0, {
          'name': fileName,
          'type': 'Uploaded Document',
          'size': 'Uploaded Just Now',
          'date': 'Just now',
          'path': filePath,
          'icon': Icons.insert_drive_file,
        });
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1D4ED8),
          content: Text('✅ File "$fileName" uploaded to site documents!'),
        ),
      );
    }
  }

  Future<void> _captureInspectionPhoto() async {
    final photoPath = await NativeDeviceService.instance.openCamera();
    if (photoPath != null && mounted) {
      final fileName = photoPath.split(Platform.pathSeparator).last;
      final state = Provider.of<AppState>(context, listen: false);
      setState(() {
        _documents.insert(0, {
          'name': 'Contractor Photo - $fileName',
          'type': 'Site Inspection Photo',
          'size': 'Camera Inspection',
          'date': 'Just now',
          'path': photoPath,
          'icon': Icons.photo_camera,
        });
      });
      state.addInspectionPhotoDirect(
        siteId: widget.site.id,
        photoPath: photoPath,
        title: 'Contractor Inspection Photo',
        notes: 'Captured on-site by lead contractor: $fileName',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF15803D),
          content: Text('📸 Inspection photo saved to site gallery!'),
        ),
      );
    }
  }

  void _showUploadPaymentInvoiceModal(BuildContext context) {
    final partyCtrl = TextEditingController(text: 'Sharma ji (Client)');
    final amtCtrl = TextEditingController(text: '50000');
    final descCtrl = TextEditingController(text: 'Milestone payment advance received');
    String type = 'received';
    String? selectedInvoicePath;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            Future<void> pickInvoicePhoto() async {
              final photo = await NativeDeviceService.instance.openCamera();
              if (photo != null) {
                setModalState(() => selectedInvoicePath = photo);
              }
            }

            Future<void> pickInvoiceFile() async {
              final file = await NativeDeviceService.instance.pickFile();
              if (file != null) {
                setModalState(() => selectedInvoicePath = file);
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Upload Invoice / Payment Proof',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const Divider(color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 8),

                    // Type Toggle
                    Row(
                      children: [
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Payment Received'),
                            selected: type == 'received',
                            selectedColor: const Color(0xFFDCFCE7),
                            labelStyle: TextStyle(
                              color: type == 'received' ? const Color(0xFF15803D) : const Color(0xFF64748B),
                              fontWeight: FontWeight.bold,
                            ),
                            onSelected: (val) => setModalState(() => type = 'received'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ChoiceChip(
                            label: const Text('Payment Paid'),
                            selected: type == 'paid',
                            selectedColor: const Color(0xFFFEE2E2),
                            labelStyle: TextStyle(
                              color: type == 'paid' ? const Color(0xFFB91C1C) : const Color(0xFF64748B),
                              fontWeight: FontWeight.bold,
                            ),
                            onSelected: (val) => setModalState(() => type = 'paid'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: partyCtrl,
                      decoration: const InputDecoration(labelText: 'Party / Client / Subcontractor Name', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: amtCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Amount (₹) *', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descCtrl,
                      decoration: const InputDecoration(labelText: 'Payment Notes / Cheque / UTR #', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 14),

                    // Image attachment
                    const Text('Attach Receipt / Screenshot / Invoice', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    const SizedBox(height: 6),
                    if (selectedInvoicePath == null)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF1D4ED8)),
                                foregroundColor: const Color(0xFF1D4ED8),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: pickInvoicePhoto,
                              icon: const Icon(Icons.camera_alt, size: 18),
                              label: const Text('Take Photo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF1D4ED8)),
                                foregroundColor: const Color(0xFF1D4ED8),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: pickInvoiceFile,
                              icon: const Icon(Icons.attach_file, size: 18),
                              label: const Text('Pick Document', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      )
                    else
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: File(selectedInvoicePath!).existsSync()
                                ? Image.file(File(selectedInvoicePath!), height: 160, width: double.infinity, fit: BoxFit.cover)
                                : Container(
                                    height: 100,
                                    color: const Color(0xFFF1F5F9),
                                    child: Center(child: Text(selectedInvoicePath!.split(Platform.pathSeparator).last)),
                                  ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: CircleAvatar(
                              radius: 14,
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.close, color: Colors.white, size: 16),
                                onPressed: () => setModalState(() => selectedInvoicePath = null),
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: () async {
                        final amt = double.tryParse(amtCtrl.text.trim()) ?? 0.0;
                        if (amt <= 0) return;
                        final state = Provider.of<AppState>(context, listen: false);
                        await state.addPaymentWithInvoice(
                          siteId: widget.site.id,
                          type: type,
                          party: partyCtrl.text.trim(),
                          amount: amt,
                          description: descCtrl.text.trim(),
                          invoicePath: selectedInvoicePath,
                        );
                        if (modalCtx.mounted) Navigator.pop(modalCtx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: Color(0xFF15803D),
                              content: Text('✅ Payment & invoice screenshot saved to ledger!'),
                            ),
                          );
                        }
                      },
                      child: const Text('Save Payment & Invoice', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showMarkPaidDialog(BuildContext context, AppState state, SubcontractorModel sub, double due) {
    final controller = TextEditingController(text: due > 0 ? (due > 10000 ? '10000' : due.toStringAsFixed(0)) : '5000');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text('Record Settlement to ${sub.name}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (₹)', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D4ED8), foregroundColor: Colors.white),
            onPressed: () {
              final amt = double.tryParse(controller.text) ?? 0.0;
              if (amt > 0) {
                state.markSubcontractorPaid(sub, amt);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: const Color(0xFF15803D),
                    content: Text('✅ Payment of ₹$amt recorded for ${sub.name}!'),
                  ),
                );
              }
            },
            child: const Text('Confirm Payment'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final currentSite = state.sites.firstWhere((s) => s.id == widget.site.id, orElse: () => widget.site);

    final siteStages = state.siteStages.where((s) => s.siteId == currentSite.id).toList();
    final siteMaterials = state.materials.where((m) => m.siteId == currentSite.id).toList();
    final siteLabour = state.labour.where((l) => l.siteId == currentSite.id).toList();
    final siteExpenses = state.expenses.where((e) => e.siteId == currentSite.id).toList();
    final sitePayments = state.payments.where((p) => p.siteId == currentSite.id).toList();
    final siteSubcontractors = state.subcontractors.where((s) => s.siteId == currentSite.id).toList();
    final photoUpdates = state.progress.where((p) => p.siteId == currentSite.id && p.photoUrl != null && p.photoUrl!.isNotEmpty).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(currentSite.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
            Text(currentSite.address, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.translate_rounded, color: Color(0xFF1D4ED8)),
            tooltip: 'Language / भाषा',
            onSelected: (code) => state.setLanguage(code),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'en', child: Text('English')),
              PopupMenuItem(value: 'hi', child: Text('हिन्दी (Hindi)')),
              PopupMenuItem(value: 'hinglish', child: Text('Hinglish')),
              PopupMenuItem(value: 'mr', child: Text('मराठी (Marathi)')),
              PopupMenuItem(value: 'gu', child: Text('ગુજરાતી (Gujarati)')),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.table_chart_rounded, color: Color(0xFF15803D)),
            tooltip: 'Export Excel Sheet',
            onPressed: () {
              ExcelExportService.instance.exportAndShareFullSiteExcel(
                site: currentSite,
                materials: siteMaterials,
                labours: siteLabour,
                expenses: siteExpenses,
                stages: siteStages,
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined, color: Color(0xFF1D4ED8)),
            tooltip: 'Export PDF Report',
            onPressed: () {
              PdfReportService.instance.previewOrSharePdf(
                site: currentSite,
                period: _selectedReportPeriod,
                labours: siteLabour,
                materials: siteMaterials,
                expenses: siteExpenses,
                progressUpdates: state.progress.where((p) => p.siteId == currentSite.id).toList(),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.map_outlined, color: Color(0xFF1D4ED8)),
            tooltip: 'Open in Maps',
            onPressed: () {
              NativeDeviceService.instance.openMap(currentSite.latitude, currentSite.longitude, currentSite.name);
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                indicator: BoxDecoration(
                  color: const Color(0xFF1D4ED8),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1D4ED8).withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: const Color(0xFF334155),
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                labelPadding: const EdgeInsets.symmetric(horizontal: 14),
                tabs: [
                  Tab(icon: const Icon(Icons.trending_up_rounded, size: 16), text: state.tr('progress'), height: 40),
                  Tab(icon: const Icon(Icons.assessment_rounded, size: 16), text: state.tr('reports'), height: 40),
                  Tab(icon: const Icon(Icons.account_balance_wallet_rounded, size: 16), text: state.tr('payments'), height: 40),
                  Tab(icon: const Icon(Icons.inventory_2_rounded, size: 16), text: state.tr('materials_labour'), height: 40),
                  Tab(icon: const Icon(Icons.folder_rounded, size: 16), text: state.tr('docs_photos'), height: 40),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1D4ED8),
        foregroundColor: Colors.white,
        elevation: 4,
        tooltip: 'AI Chatbot',
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (_) => const VoiceAiAssistantScreen()));
        },
        child: const Icon(Icons.chat_bubble_rounded),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. PROGRESS TAB (Real-time progress, supervisor on-site presence, activity checklist)
          _buildProgressTab(context, state, currentSite, siteStages),
          // 2. REPORTS TAB (Daily, Weekly, Monthly costing reports & PDF export)
          _buildReportsTab(context, state, currentSite, siteMaterials, siteLabour, siteExpenses),
          // 3. PAYMENTS & DUES TAB (Bill summary, client receivables, upload screenshot)
          _buildPaymentsTab(context, state, currentSite, sitePayments, siteSubcontractors),
          // 4. MATERIALS & LABOUR TAB (Ledger breakdown)
          _buildMaterialsLabourTab(siteMaterials, siteLabour, siteExpenses),
          // 5. DOCS & PHOTOS TAB (Blueprints, challans, inspection photos)
          _buildDocsAndPhotosTab(photoUpdates),
        ],
      ),
    );
  }

  // =========================================================================
  // TAB 1: PROGRESS
  // =========================================================================
  Widget _buildProgressTab(BuildContext context, AppState state, SiteModel site, List<SiteStageModel> stages) {
    final now = DateTime.now();
    final totalSpend = state.getSiteTotalSpend(site.id);
    final remainingBudget = state.getSiteRemainingBudget(site);
    final isOverBudget = state.isSiteOverBudget(site);
    final budgetOverrun = state.getSiteBudgetOverrun(site);

    final completedCount = stages.where((s) => s.isCompleted).length;
    final delayedCount = stages.where((s) => s.status == 'delayed' || s.isOverdue(now)).length;
    final inProgressCount = stages.where((s) => s.status == 'in_progress').length;
    final pendingCount = stages.length - completedCount - delayedCount - inProgressCount;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // A. Project Summary Card
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 14),
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Overall Site Progress', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    Text('${site.progressPercentage}% Complete', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (site.progressPercentage / 100.0).clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: const Color(0xFFE2E8F0),
                    valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF1D4ED8)),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Target Deadline: ${site.targetDate}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                    Text('Approved Budget: ₹${(site.budget / 100000).toStringAsFixed(1)}L', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Total Spend to Date: ₹${totalSpend.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                    Text(
                      isOverBudget ? 'Overrun: ₹${budgetOverrun.toStringAsFixed(0)}' : 'Remaining: ₹${remainingBudget.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isOverBudget ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _buildChip('Completed', completedCount, const Color(0xFFDCFCE7), const Color(0xFF15803D)),
                    _buildChip('In Progress', inProgressCount, const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
                    _buildChip('Delayed', delayedCount, const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
                    _buildChip('Pending', pendingCount > 0 ? pendingCount : 0, const Color(0xFFF1F5F9), const Color(0xFF64748B)),
                  ],
                ),
              ],
            ),
          ),
        ),

        // B. Supervisor On-Site Presence Card
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 14),
          color: const Color(0xFF1E40AF),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Supervisor: Ramesh Kumar', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                        SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(Icons.fiber_manual_record, color: Color(0xFF86EFAC), size: 10),
                            SizedBox(width: 4),
                            Text('Checked In & Active On-Site', style: TextStyle(color: Color(0xFFBBF7D0), fontSize: 11, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(10)),
                      child: const Text('LIVE GPS', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Inside Geofence: 38m from site center (Radius: ${site.geofenceRadius}m)',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF1D4ED8),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          NativeDeviceService.instance.openMap(site.latitude, site.longitude, '${site.name} (Supervisor On-Site)');
                        },
                        icon: const Icon(Icons.map, size: 16),
                        label: const Text('View on Maps', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF15803D),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          NativeDeviceService.instance.makePhoneCall('+919812345678');
                        },
                        icon: const Icon(Icons.call, size: 16),
                        label: const Text('Call Supervisor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // C. Progress Trend Curve Chart
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 14),
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Progress Trend Curve (S-Curve)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                const SizedBox(height: 2),
                const Text('Real-time timeline progression vs planned schedule', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                const SizedBox(height: 16),
                SizedBox(
                  height: 140,
                  child: LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (val, meta) {
                              switch (val.toInt()) {
                                case 0:
                                  return const Text('Jan', style: TextStyle(fontSize: 10, color: Color(0xFF64748B)));
                                case 1:
                                  return const Text('Feb', style: TextStyle(fontSize: 10, color: Color(0xFF64748B)));
                                case 2:
                                  return const Text('Mar', style: TextStyle(fontSize: 10, color: Color(0xFF64748B)));
                                case 3:
                                  return const Text('Today', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8)));
                                case 4:
                                  return const Text('Target', style: TextStyle(fontSize: 10, color: Color(0xFF64748B)));
                              }
                              return const SizedBox();
                            },
                          ),
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      minX: 0,
                      maxX: 4,
                      minY: 0,
                      maxY: 100,
                      lineBarsData: [
                        LineChartBarData(
                          spots: [
                            const FlSpot(0, 0),
                            const FlSpot(1, 15),
                            const FlSpot(2, 28),
                            FlSpot(3, site.progressPercentage.toDouble()),
                            const FlSpot(4, 100),
                          ],
                          isCurved: true,
                          color: const Color(0xFF1D4ED8),
                          barWidth: 3,
                          isStrokeCapRound: true,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: const Color(0xFFDBEAFE).withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // D. Construction Activity Checklist
        const Text('Construction Activities & Milestones', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        if (stages.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No activities created yet for this project.')),
          )
        else
          ...stages.map((stage) {
            final isOverdue = stage.isOverdue(now);
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: stage.isCompleted ? const Color(0xFF86EFAC) : (isOverdue ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0)),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            stage.stageName,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              decoration: stage.isCompleted ? TextDecoration.lineThrough : null,
                              color: stage.isCompleted ? const Color(0xFF64748B) : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: stage.isCompleted
                                ? const Color(0xFFDCFCE7)
                                : (isOverdue ? const Color(0xFFFEE2E2) : const Color(0xFFDBEAFE)),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            stage.isCompleted ? 'Completed' : (isOverdue ? 'Delayed' : '${stage.completionPercent}%'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: stage.isCompleted
                                  ? const Color(0xFF15803D)
                                  : (isOverdue ? const Color(0xFFB91C1C) : const Color(0xFF1D4ED8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Weight: ${stage.weightagePercent.toStringAsFixed(0)}% • Target: ${stage.plannedEndDate}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                        Text(stage.assignedTo, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (stage.completionPercent / 100.0).clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: const Color(0xFFF1F5F9),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          stage.isCompleted ? const Color(0xFF15803D) : const Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
    );
  }

  // =========================================================================
  // TAB 2: REPORTS (Daily, Weekly, Monthly with distinct costing)
  // =========================================================================
  Widget _buildReportsTab(
    BuildContext context,
    AppState state,
    SiteModel site,
    List<MaterialModel> materials,
    List<LabourAttendanceModel> labour,
    List<ExpenseModel> expenses,
  ) {
    final now = DateTime.now();
    final todayStr = now.toIso8601String().split('T')[0];
    final sevenDaysAgo = now.subtract(const Duration(days: 7));
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    // Filter by period
    List<MaterialModel> filteredMat = materials;
    List<LabourAttendanceModel> filteredLab = labour;
    List<ExpenseModel> filteredExp = expenses;

    if (_selectedReportPeriod == 'Daily') {
      filteredMat = materials.where((m) => m.date == todayStr).toList();
      filteredLab = labour.where((l) => l.date == todayStr).toList();
      filteredExp = expenses.where((e) => e.date == todayStr).toList();
    } else if (_selectedReportPeriod == 'Weekly') {
      filteredMat = materials.where((m) {
        final d = DateTime.tryParse(m.date);
        return d != null && d.isAfter(sevenDaysAgo);
      }).toList();
      filteredLab = labour.where((l) {
        final d = DateTime.tryParse(l.date);
        return d != null && d.isAfter(sevenDaysAgo);
      }).toList();
      filteredExp = expenses.where((e) => true).toList();
    } else if (_selectedReportPeriod == 'Monthly') {
      filteredMat = materials.where((m) {
        final d = DateTime.tryParse(m.date);
        return d != null && d.isAfter(thirtyDaysAgo);
      }).toList();
      filteredLab = labour.where((l) {
        final d = DateTime.tryParse(l.date);
        return d != null && d.isAfter(thirtyDaysAgo);
      }).toList();
      filteredExp = expenses;
    }

    final totalMat = filteredMat.fold(0.0, (s, m) => s + m.cost);
    final totalLab = filteredLab.fold(0.0, (s, l) => s + (l.count * l.wageRate));
    final totalExp = filteredExp.fold(0.0, (s, e) => s + e.amount);
    final grandTotal = totalMat + totalLab + totalExp;
    final totalWorkers = filteredLab.fold(0, (s, l) => s + l.count);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Period Selector
        Row(
          children: ['Daily', 'Weekly', 'Monthly', 'All Time'].map((p) {
            final isSel = _selectedReportPeriod == p;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: ChoiceChip(
                  label: Text(p, style: TextStyle(fontSize: 11, fontWeight: isSel ? FontWeight.bold : FontWeight.normal)),
                  selected: isSel,
                  selectedColor: const Color(0xFF1D4ED8),
                  labelStyle: TextStyle(color: isSel ? Colors.white : const Color(0xFF0F172A)),
                  onSelected: (val) => setState(() => _selectedReportPeriod = p),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),

        // Spend Summary Card
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 14),
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFBFDBFE)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('$_selectedReportPeriod Spend Summary', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
                      child: Text('₹${grandTotal.toStringAsFixed(0)} Total', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildReportMetric('Materials', '₹${totalMat.toStringAsFixed(0)}', const Color(0xFF1D4ED8)),
                    _buildReportMetric('Labour Wages', '₹${totalLab.toStringAsFixed(0)}', const Color(0xFF15803D)),
                    _buildReportMetric('Expenses', '₹${totalExp.toStringAsFixed(0)}', const Color(0xFFEA580C)),
                  ],
                ),
                const SizedBox(height: 12),
                Text('Total Worker Roster Logged: $totalWorkers workers', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1D4ED8),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                        onPressed: () {
                          PdfReportService.instance.previewOrSharePdf(
                            site: site,
                            period: _selectedReportPeriod,
                            labours: filteredLab,
                            materials: filteredMat,
                            expenses: filteredExp,
                            progressUpdates: state.progress.where((p) => p.siteId == site.id).toList(),
                          );
                        },
                        icon: const Icon(Icons.download, size: 16),
                        label: const Text('Download PDF', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF15803D)),
                          foregroundColor: const Color(0xFF15803D),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () {
                          PdfReportService.instance.previewOrSharePdf(
                            site: site,
                            period: _selectedReportPeriod,
                            labours: filteredLab,
                            materials: filteredMat,
                            expenses: filteredExp,
                            progressUpdates: state.progress.where((p) => p.siteId == site.id).toList(),
                          );
                        },
                        icon: const Icon(Icons.share, size: 16),
                        label: const Text('WhatsApp Share', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF15803D),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    onPressed: () {
                      ExcelExportService.instance.exportAndShareFullSiteExcel(
                        site: site,
                        materials: filteredMat,
                        labours: filteredLab,
                        expenses: filteredExp,
                        stages: state.siteStages.where((s) => s.siteId == site.id).toList(),
                        payments: state.payments.where((p) => p.siteId == site.id).toList(),
                      );
                    },
                    icon: const Icon(Icons.table_chart_rounded, size: 18),
                    label: const Text('📊 Download Excel Sheet (.csv / xlsx)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Materials in period
        Text('Materials in $_selectedReportPeriod Period', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        if (filteredMat.isEmpty)
          const Text('No material entries in this period.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B)))
        else
          ...filteredMat.map((m) => Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 6),
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Color(0xFFE2E8F0))),
                child: ListTile(
                  dense: true,
                  title: Text(m.item.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  subtitle: Text('${m.quantity} ${m.unit} • ${m.supplier} • ${m.date}'),
                  trailing: Text('₹${m.cost.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                ),
              )),
        const SizedBox(height: 12),

        // Labour in period
        Text('Labour Attendance in $_selectedReportPeriod Period', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 6),
        if (filteredLab.isEmpty)
          const Text('No labour logged in this period.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B)))
        else
          ...filteredLab.map((l) => Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 6),
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Color(0xFFE2E8F0))),
                child: ListTile(
                  dense: true,
                  title: Text('${l.count} ${l.trade.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  subtitle: Text('₹${l.wageRate}/day • ${l.date}'),
                  trailing: Text('₹${(l.count * l.wageRate).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
                ),
              )),
        const SizedBox(height: 40),
      ],
    );
  }

  // =========================================================================
  // TAB 3: PAYMENTS & DUES
  // =========================================================================
  Widget _buildPaymentsTab(
    BuildContext context,
    AppState state,
    SiteModel site,
    List<PaymentModel> payments,
    List<SubcontractorModel> subcontractors,
  ) {
    final received = payments.where((p) => p.type == 'received').fold(0.0, (s, p) => s + p.amount);
    final clientPending = (site.budget - received).clamp(0.0, site.budget);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // A. Billing & Receivables Summary Card
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 14),
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Client Invoices & Receivables', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    Chip(
                      label: Text('Receivables', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                      backgroundColor: Color(0xFFEFF6FF),
                      padding: EdgeInsets.zero,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildReportMetric('Total Billing', '₹${(site.budget / 100000).toStringAsFixed(1)}L', const Color(0xFF0F172A)),
                    _buildReportMetric('Received', '₹${received.toStringAsFixed(0)}', const Color(0xFF15803D)),
                    _buildReportMetric('Pending Due', '₹${clientPending.toStringAsFixed(0)}', const Color(0xFFEA580C)),
                  ],
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  onPressed: () => _showUploadPaymentInvoiceModal(context),
                  icon: const Icon(Icons.add_photo_alternate, size: 18),
                  label: const Text('+ Upload Invoice / Payment Screenshot', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
              ],
            ),
          ),
        ),

        // B. Subcontractor Payables
        const Text('Subcontractor Payables & Dues', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        if (subcontractors.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('No subcontractors assigned.'))
        else
          ...subcontractors.map((sub) {
            final due = sub.contractAmount - sub.paidAmount;
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sub.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(sub.trade, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('Due: ₹${due.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB91C1C), fontSize: 13)),
                            Text('Contract: ₹${sub.contractAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFF1D4ED8)),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            onPressed: () => _showMarkPaidDialog(context, state, sub, due),
                            child: const Text('Mark Paid', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.phone, color: Color(0xFF15803D), size: 20),
                          onPressed: () => NativeDeviceService.instance.makePhoneCall(sub.phone),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 14),

        // C. Payment Ledger History with Screenshots
        const Text('Payment Transaction History & Proofs', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        if (payments.isEmpty)
          const Text('No payment records logged.')
        else
          ...payments.reversed.map((p) {
            final isRec = p.type == 'received';
            final hasPhoto = p.invoiceUrl != null && p.invoiceUrl!.isNotEmpty && File(p.invoiceUrl!).existsSync();
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: isRec ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                  child: Icon(isRec ? Icons.arrow_downward : Icons.arrow_upward, color: isRec ? const Color(0xFF15803D) : const Color(0xFFB91C1C), size: 16),
                ),
                title: Text(p.party, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('${p.date} • ${p.description}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (hasPhoto)
                      GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (_) => Dialog(
                              child: Image.file(File(p.invoiceUrl!), fit: BoxFit.contain),
                            ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Image.file(File(p.invoiceUrl!), width: 36, height: 36, fit: BoxFit.cover),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Text(
                      '${isRec ? "+" : "-"}₹${p.amount.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: isRec ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
    );
  }

  // =========================================================================
  // TAB 4: MATERIALS & LABOUR
  // =========================================================================
  Widget _buildMaterialsLabourTab(
    List<MaterialModel> materials,
    List<LabourAttendanceModel> labour,
    List<ExpenseModel> expenses,
  ) {
    final matTotal = materials.fold(0.0, (s, m) => s + m.cost);
    final labTotal = labour.fold(0.0, (s, l) => s + (l.count * l.wageRate));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // A. Top Action Bar: Download Excel Sheet
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: () {
              ExcelExportService.instance.exportMaterialsExcel(
                site: widget.site,
                materials: materials,
                labours: labour,
              );
            },
            icon: const Icon(Icons.table_chart_rounded, size: 18),
            label: const Text('📊 Download Materials & Labour Excel (.csv / xlsx)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 12),

        // Materials Summary Card (Royal Blue Gradient)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1E3A8A).withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('TOTAL MATERIALS SPENT', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)),
                  ),
                  const SizedBox(height: 8),
                  Text('₹${matTotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text('${materials.length} deliveries logged', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 24),
              ),
            ],
          ),
        ),
        ...materials.map((m) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 6),
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: ListTile(
                dense: true,
                title: Text(m.item.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                subtitle: Text('${m.quantity} ${m.unit} • ${m.supplier} • ${m.date}'),
                trailing: Text('₹${m.cost.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
              ),
            )),
        const SizedBox(height: 16),

        // Labour Summary Card (Emerald Green Gradient)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF065F46), Color(0xFF059669)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF065F46).withOpacity(0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('TOTAL LABOUR WAGES', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)),
                  ),
                  const SizedBox(height: 8),
                  Text('₹${labTotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text('${labour.fold(0, (s, l) => s + l.count)} worker days', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.groups_rounded, color: Colors.white, size: 24),
              ),
            ],
          ),
        ),
        ...labour.map((l) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 6),
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: ListTile(
                dense: true,
                title: Text('${l.count} ${l.trade.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                subtitle: Text('Wage: ₹${l.wageRate}/day • ${l.date}'),
                trailing: Text('₹${(l.count * l.wageRate).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
              ),
            )),
        const SizedBox(height: 40),
      ],
    );
  }

  // =========================================================================
  // TAB 5: DOCS & PHOTOS
  // =========================================================================
  Widget _buildDocsAndPhotosTab(List<ProgressUpdateModel> photoUpdates) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Action Bar
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  elevation: 0,
                ),
                onPressed: _uploadDocument,
                icon: const Icon(Icons.upload_file, size: 18),
                label: const Text('Upload Blueprint/Doc', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF1D4ED8)),
                  foregroundColor: const Color(0xFF1D4ED8),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: _captureInspectionPhoto,
                icon: const Icon(Icons.camera_alt, size: 18),
                label: const Text('Take Photo', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Architectural Drawings
        const Text('Architectural CAD & Blueprints', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        ..._documents.map((doc) => Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 8),
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFE2E8F0))),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: Icon(doc['icon'] as IconData, color: const Color(0xFF1D4ED8), size: 18),
                ),
                title: Text(doc['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text('${doc['type']} • ${doc['size']} • ${doc['date']}'),
                trailing: const Icon(Icons.download, size: 18, color: Color(0xFF64748B)),
              ),
            )),
        const SizedBox(height: 16),

        // Site Inspection Photos
        const Text('Site Inspection Photos', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        if (photoUpdates.isEmpty)
          const Text('No photos taken yet.', style: TextStyle(color: Color(0xFF64748B), fontSize: 12))
        else
          ...photoUpdates.reversed.map((p) {
            final fileExists = p.photoUrl != null && File(p.photoUrl!).existsSync();
            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 12),
              color: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFE2E8F0))),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.photoUrl != null)
                    fileExists
                        ? Image.file(File(p.photoUrl!), height: 180, width: double.infinity, fit: BoxFit.cover)
                        : Container(
                            height: 120,
                            color: const Color(0xFFF1F5F9),
                            child: const Center(child: Icon(Icons.image, size: 40, color: Color(0xFF94A3B8))),
                          ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.milestone, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 2),
                        Text(p.description, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        const SizedBox(height: 4),
                        Text(p.date, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildChip(String label, int count, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(6)),
      child: Text('$label: $count', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textColor)),
    );
  }

  Widget _buildReportMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
