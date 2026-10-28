import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../../services/native_device_service.dart';
import '../../services/image_classifier_service.dart';
import 'quick_add_update_modal.dart';

class SiteWorkspaceScreen extends StatefulWidget {
  final SiteModel site;

  const SiteWorkspaceScreen({super.key, required this.site});

  @override
  State<SiteWorkspaceScreen> createState() => _SiteWorkspaceScreenState();
}

class _SiteWorkspaceScreenState extends State<SiteWorkspaceScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).selectSite(widget.site);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- MODAL: ADD DAILY UPDATE ---
  void _showAddDailyUpdateModal(BuildContext context, List<SiteStageModel> stages) {
    if (stages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one construction activity first.')),
      );
      return;
    }

    String selectedStageId = stages.first.id;
    int completionPercent = stages.first.completionPercent;
    bool isTaskCompleted = stages.first.isCompleted;
    final expenseCtrl = TextEditingController();
    final materialsCtrl = TextEditingController();
    final workersCtrl = TextEditingController(text: '6');
    final notesCtrl = TextEditingController();

    bool hasDelay = false;
    final delayReasonCtrl = TextEditingController();
    final delayDaysCtrl = TextEditingController(text: '2');
    final additionalCostCtrl = TextEditingController(text: '3000');

    String? selectedPhotoPath;
    ImageClassificationResult? mlResult;
    bool isClassifying = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final activeStage = stages.firstWhere((s) => s.id == selectedStageId, orElse: () => stages.first);

            Future<void> pickOrCapturePhoto() async {
              final photoPath = await NativeDeviceService.instance.openCamera();
              if (photoPath != null) {
                setModalState(() {
                  selectedPhotoPath = photoPath;
                  isClassifying = true;
                });

                final res = await ImageClassifierService.instance.classifyImage(
                  photoUrlOrPath: photoPath,
                  hintScenario: activeStage.stageName,
                );

                setModalState(() {
                  mlResult = res;
                  isClassifying = false;
                });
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
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Add Daily Work Update',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const Divider(color: Color(0xFFE2E8F0)),
                    const SizedBox(height: 8),

                    // 1. Activity Selection
                    const Text('Construction Activity *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: selectedStageId,
                          isExpanded: true,
                          items: stages.map((s) {
                            return DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                '${s.stageName} (${s.completionPercent}%)',
                                style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              final stg = stages.firstWhere((s) => s.id == val);
                              setModalState(() {
                                selectedStageId = val;
                                completionPercent = stg.completionPercent;
                                isTaskCompleted = stg.isCompleted;
                              });
                            }
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Completion Percentage Slider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Activity Completion', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                        Text('$completionPercent%', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                      ],
                    ),
                    Slider(
                      value: completionPercent.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      activeColor: const Color(0xFF1D4ED8),
                      inactiveColor: const Color(0xFFE2E8F0),
                      label: '$completionPercent%',
                      onChanged: isTaskCompleted
                          ? null
                          : (val) {
                              setModalState(() => completionPercent = val.round());
                            },
                    ),

                    // 3. Task Completed Checkbox
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: const Color(0xFF15803D),
                      dense: true,
                      title: const Text('Mark this activity 100% completed today', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                      value: isTaskCompleted,
                      onChanged: (val) {
                        setModalState(() {
                          isTaskCompleted = val ?? false;
                          if (isTaskCompleted) completionPercent = 100;
                        });
                      },
                    ),
                    const SizedBox(height: 12),

                    // 4. Financial & Work Inputs
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: expenseCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Today\'s Expense (₹)',
                              hintText: 'e.g. 5000',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: workersCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Workers Present',
                              hintText: 'e.g. 8',
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Materials Used
                    TextField(
                      controller: materialsCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Materials Used Today',
                        hintText: 'e.g. 25 bags cement, 500 red bricks',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 5. Delay Reporting Toggle
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: const Color(0xFFB91C1C),
                      title: const Text('Report Delay or Work Risk', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                      value: hasDelay,
                      onChanged: (val) => setModalState(() => hasDelay = val),
                    ),

                    if (hasDelay) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: delayReasonCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Reason for Delay *',
                                hintText: 'e.g. Cement delivery delayed, rain halted pour',
                                filled: true,
                                fillColor: Colors.white,
                                border: OutlineInputBorder(),
                                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: delayDaysCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Est. Delay (Days)',
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: additionalCostCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Extra Cost Impact (₹)',
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(),
                                      contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],

                    // Notes
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Supervisor Notes / Observations',
                        hintText: 'Work quality, alignment check, contractor instructions...',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.all(10),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 6. Camera / ML Image Classification
                    const Text('Site Work Photo (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    const SizedBox(height: 6),
                    if (selectedPhotoPath == null)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF1D4ED8)),
                          foregroundColor: const Color(0xFF1D4ED8),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: pickOrCapturePhoto,
                        icon: const Icon(Icons.camera_alt_outlined, size: 18),
                        label: const Text('Capture Site Photo & Run AI Vision', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      )
                    else ...[
                      // Single Clean Preview
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: File(selectedPhotoPath!).existsSync()
                                ? Image.file(File(selectedPhotoPath!), height: 160, width: double.infinity, fit: BoxFit.cover)
                                : Container(
                                    height: 120,
                                    color: const Color(0xFFF1F5F9),
                                    child: const Center(child: Icon(Icons.image, size: 40, color: Color(0xFF64748B))),
                                  ),
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.close, color: Colors.white, size: 16),
                                onPressed: () {
                                  setModalState(() {
                                    selectedPhotoPath = null;
                                    mlResult = null;
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      if (isClassifying)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1D4ED8))),
                              SizedBox(width: 10),
                              Text('Running AI vision model on photo...', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                            ],
                          ),
                        )
                      else if (mlResult != null) ...[
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.auto_awesome, size: 16, color: Color(0xFF1D4ED8)),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      'ML Prediction: ${mlResult!.label} (${(mlResult!.confidence * 100).toInt()}% Confidence)',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF1D4ED8)),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Suggested Visual Progress: ${mlResult!.suggestedPercentage}% (Visual estimate suggestion. Supervisor confirmation required).',
                                style: const TextStyle(fontSize: 11, color: Color(0xFF1E3A8A)),
                              ),
                              const SizedBox(height: 6),
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF1D4ED8),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  elevation: 0,
                                ),
                                onPressed: () {
                                  setModalState(() {
                                    completionPercent = mlResult!.suggestedPercentage;
                                    if (completionPercent >= 100) isTaskCompleted = true;
                                  });
                                },
                                child: Text('Apply AI Suggestion ($completionPercent -> ${mlResult!.suggestedPercentage}%)', style: const TextStyle(fontSize: 11)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 20),

                    // Submit Button
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1D4ED8),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        final state = Provider.of<AppState>(context, listen: false);
                        await state.addDailyUpdate(
                          siteId: widget.site.id,
                          stageId: selectedStageId,
                          todayCompletionPercent: completionPercent,
                          isCompleted: isTaskCompleted,
                          expenseToday: double.tryParse(expenseCtrl.text.trim()),
                          materialsUsed: materialsCtrl.text.trim(),
                          workerCount: int.tryParse(workersCtrl.text.trim()),
                          delayReason: hasDelay ? delayReasonCtrl.text.trim() : null,
                          estimatedDelayDays: hasDelay ? int.tryParse(delayDaysCtrl.text.trim()) : null,
                          additionalCost: hasDelay ? double.tryParse(additionalCostCtrl.text.trim()) : null,
                          notes: notesCtrl.text.trim(),
                          photoPath: selectedPhotoPath,
                        );

                        if (modalCtx.mounted) Navigator.pop(modalCtx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              backgroundColor: Color(0xFF15803D),
                              content: Text('✅ Daily work update saved and synced with contractor!'),
                            ),
                          );
                        }
                      },
                      child: const Text('Save Daily Update', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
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

  // --- MODAL: ADD CUSTOM ACTIVITY ---
  void _showAddActivityModal(BuildContext context) {
    final nameCtrl = TextEditingController();
    final weightCtrl = TextEditingController(text: '10');
    final dateCtrl = TextEditingController(text: '2026-11-30');
    final assignedCtrl = TextEditingController(text: 'Vikram Malhotra (Lead Contractor)');

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text('Add Construction Activity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Activity Name (e.g. Flooring, Painting)')),
                const SizedBox(height: 10),
                TextField(controller: weightCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weightage % (1-100)')),
                const SizedBox(height: 10),
                TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Planned Deadline (YYYY-MM-DD)')),
                const SizedBox(height: 10),
                TextField(controller: assignedCtrl, decoration: const InputDecoration(labelText: 'Assigned Person / Contractor')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D4ED8), foregroundColor: Colors.white),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final state = Provider.of<AppState>(context, listen: false);
                await state.addCustomActivity(
                  siteId: widget.site.id,
                  stageName: nameCtrl.text.trim(),
                  weightagePercent: double.tryParse(weightCtrl.text.trim()) ?? 10.0,
                  plannedEndDate: dateCtrl.text.trim(),
                  assignedTo: assignedCtrl.text.trim(),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Add Activity'),
            ),
          ],
        );
      },
    );
  }

  // --- MODAL: EDIT ACTIVITY DETAILS ---
  void _showEditActivityModal(BuildContext context, SiteStageModel stage) {
    int percent = stage.completionPercent;
    String status = stage.status;
    final dateCtrl = TextEditingController(text: stage.plannedEndDate);
    final assignedCtrl = TextEditingController(text: stage.assignedTo);

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dCtx, setDState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              title: Text('Edit: ${stage.stageName}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Completion %:'),
                        Text('$percent%', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                      ],
                    ),
                    Slider(
                      value: percent.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      activeColor: const Color(0xFF1D4ED8),
                      onChanged: (val) => setDState(() => percent = val.round()),
                    ),
                    const SizedBox(height: 8),
                    const Text('Status:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                    DropdownButton<String>(
                      value: status,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'not_started', child: Text('Pending / Not Started')),
                        DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                        DropdownMenuItem(value: 'at_risk', child: Text('At Risk')),
                        DropdownMenuItem(value: 'delayed', child: Text('Delayed')),
                        DropdownMenuItem(value: 'completed', child: Text('Completed (100%)')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDState(() {
                            status = val;
                            if (val == 'completed') percent = 100;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Planned Deadline (YYYY-MM-DD)')),
                    const SizedBox(height: 8),
                    TextField(controller: assignedCtrl, decoration: const InputDecoration(labelText: 'Assigned Contractor')),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D4ED8), foregroundColor: Colors.white),
                  onPressed: () async {
                    final state = Provider.of<AppState>(context, listen: false);
                    await state.updateActivity(
                      stageId: stage.id,
                      siteId: stage.siteId,
                      completionPercent: percent,
                      status: status,
                      plannedEndDate: dateCtrl.text.trim(),
                      assignedTo: assignedCtrl.text.trim(),
                    );
                    Navigator.pop(ctx);
                  },
                  child: const Text('Update'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final siteMaterials = state.materials.where((m) => m.siteId == widget.site.id).toList();
    final siteLabour = state.labour.where((l) => l.siteId == widget.site.id).toList();
    final siteExpenses = state.expenses.where((e) => e.siteId == widget.site.id).toList();
    final siteStages = state.siteStages.where((s) => s.siteId == widget.site.id).toList();
    final photoUpdates = state.progress.where((p) => p.siteId == widget.site.id && p.photoUrl != null && p.photoUrl!.isNotEmpty).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(49),
          child: Column(
            children: [
              TabBar(
                controller: _tabController,
                isScrollable: true,
                indicatorColor: const Color(0xFF1D4ED8),
                indicatorWeight: 2.5,
                labelColor: const Color(0xFF1D4ED8),
                unselectedLabelColor: const Color(0xFF64748B),
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                tabs: [
                  Tab(icon: const Icon(Icons.trending_up_rounded, size: 18), text: state.tr('progress')),
                  Tab(icon: const Icon(Icons.inventory_2_outlined, size: 18), text: state.tr('materials')),
                  Tab(icon: const Icon(Icons.groups_outlined, size: 18), text: state.tr('labour')),
                  Tab(icon: const Icon(Icons.account_balance_wallet_outlined, size: 18), text: state.tr('expenses')),
                  Tab(icon: const Icon(Icons.photo_camera_outlined, size: 18), text: state.tr('photos')),
                  Tab(icon: const Icon(Icons.phone_in_talk_outlined, size: 18), text: state.tr('team_calling')),
                ],
              ),
              Container(color: const Color(0xFFE2E8F0), height: 1),
            ],
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.site.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
            Text(widget.site.address, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.language_rounded, color: Color(0xFF1D4ED8)),
            tooltip: 'Language / भाषा',
            onPressed: () => _showLanguageDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.map_outlined, color: Color(0xFF1D4ED8)),
            tooltip: 'Open in Maps',
            onPressed: () {
              NativeDeviceService.instance.openMap(widget.site.latitude, widget.site.longitude, widget.site.name);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1D4ED8),
        foregroundColor: Colors.white,
        elevation: 4,
        tooltip: '1-Click Voice AI Update',
        onPressed: () {
          QuickAddUpdateModal.show(context, siteId: widget.site.id);
        },
        child: const Icon(Icons.mic_rounded),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. PROGRESS TAB (Main functional progress tracking engine)
          _buildProgressTab(state, siteStages),
          // 2. MATERIALS TAB
          _buildMaterialsTab(siteMaterials),
          // 3. LABOUR TAB
          _buildLabourTab(siteLabour),
          // 4. EXPENSES TAB
          _buildExpensesTab(siteExpenses),
          // 5. SITE PHOTOS TAB
          _buildPhotosTab(photoUpdates),
          // 6. CALLING TAB
          _buildCallingTab(),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    final state = Provider.of<AppState>(context, listen: false);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Language Preference / भाषा चुनें', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('English (Default)'),
              trailing: state.currentLanguage == 'en' ? const Icon(Icons.check, color: Color(0xFF1D4ED8)) : null,
              onTap: () {
                state.setLanguage('en');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('हिंदी (Hindi)'),
              trailing: state.currentLanguage == 'hi' ? const Icon(Icons.check, color: Color(0xFF1D4ED8)) : null,
              onTap: () {
                state.setLanguage('hi');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('Hinglish (हिंदी + English)'),
              trailing: state.currentLanguage == 'hinglish' ? const Icon(Icons.check, color: Color(0xFF1D4ED8)) : null,
              onTap: () {
                state.setLanguage('hinglish');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('मराठी (Marathi)'),
              trailing: state.currentLanguage == 'mr' ? const Icon(Icons.check, color: Color(0xFF1D4ED8)) : null,
              onTap: () {
                state.setLanguage('mr');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              title: const Text('ગુજરાતી (Gujarati)'),
              trailing: state.currentLanguage == 'gu' ? const Icon(Icons.check, color: Color(0xFF1D4ED8)) : null,
              onTap: () {
                state.setLanguage('gu');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- 1. PROGRESS TAB IMPLEMENTATION ---
  Widget _buildProgressTab(AppState state, List<SiteStageModel> stages) {
    final now = DateTime.now();
    final currentSite = state.sites.firstWhere((s) => s.id == widget.site.id, orElse: () => widget.site);

    final totalSpend = state.getSiteTotalSpend(currentSite.id);
    final remainingBudget = state.getSiteRemainingBudget(currentSite);
    final isOverBudget = state.isSiteOverBudget(currentSite);
    final budgetOverrun = state.getSiteBudgetOverrun(currentSite);

    final completedCount = stages.where((s) => s.isCompleted).length;
    final delayedCount = stages.where((s) => s.status == 'delayed' || s.isOverdue(now)).length;
    final inProgressCount = stages.where((s) => s.status == 'in_progress').length;
    final pendingCount = stages.length - completedCount - delayedCount - inProgressCount;

    // Past daily snapshots / progress events for this site
    final historyEvents = state.progressEvents.where((e) => e.siteId == currentSite.id).toList();

    final computedProgress = stages.isNotEmpty
        ? (stages.fold<double>(0.0, (sum, s) => sum + (s.completionPercent * s.weightagePercent) / 100.0)).round().clamp(0, 100)
        : currentSite.progressPercentage;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // A. PROJECT SUMMARY CARD
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Overall Progress', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                        Text(
                          '$computedProgress% Completed',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8)),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Text(
                        'Target: ${currentSite.targetDate.isNotEmpty ? currentSite.targetDate : "Dec 2026"}',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (computedProgress / 100.0).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: const Color(0xFFF1F5F9),
                    color: computedProgress == 100
                        ? const Color(0xFF15803D)
                        : const Color(0xFF1D4ED8),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(color: Color(0xFFE2E8F0)),
                const SizedBox(height: 10),

                // Financials Grid
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Approved Budget', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          const SizedBox(height: 2),
                          Text('₹${(currentSite.budget / 100000).toStringAsFixed(1)}L', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Spent', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                          const SizedBox(height: 2),
                          Text('₹${(totalSpend / 100000).toStringAsFixed(1)}L', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isOverBudget ? 'Budget Overrun' : 'Remaining', style: TextStyle(fontSize: 11, color: isOverBudget ? const Color(0xFFB91C1C) : const Color(0xFF64748B))),
                          const SizedBox(height: 2),
                          Text(
                            isOverBudget
                                ? '-₹${(budgetOverrun / 1000).toStringAsFixed(0)}k'
                                : '₹${(remainingBudget / 100000).toStringAsFixed(1)}L',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isOverBudget ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                if (isOverBudget) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Color(0xFFB91C1C), size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Warning: Site spending has exceeded approved budget by ₹${budgetOverrun.toStringAsFixed(0)}.',
                            style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 14),
                // Activity Status Count Badges
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildCountChip('Completed', completedCount, const Color(0xFFDCFCE7), const Color(0xFF15803D)),
                    _buildCountChip('In Progress', inProgressCount, const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
                    _buildCountChip('Delayed', delayedCount, const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
                    _buildCountChip('Pending', pendingCount > 0 ? pendingCount : 0, const Color(0xFFF1F5F9), const Color(0xFF64748B)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // B. ACTION BUTTONS (Clean, High Contrast)
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1D4ED8),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                onPressed: () => _showAddDailyUpdateModal(context, stages),
                icon: const Icon(Icons.add_task_rounded, size: 18),
                label: const Text('+ Add Daily Update', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFBFDBFE)),
                backgroundColor: const Color(0xFFDBEAFE),
                foregroundColor: const Color(0xFF1D4ED8),
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => _showAddActivityModal(context),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('New Activity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // C. ACTIVITY CHECKLIST HEADER
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Construction Activities',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
            Text(
              'Tap checkbox to complete',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // D. ACTIVITIES CHECKLIST CARDS
        if (stages.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No activities created yet for this project.')),
          )
        else
          ...stages.map((stage) {
            final isOverdue = stage.isOverdue(now);
            final daysOver = stage.daysOverdue(now);

            return Card(
              elevation: 0,
              margin: const EdgeInsets.only(bottom: 10),
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: stage.isCompleted
                      ? const Color(0xFF86EFAC)
                      : (isOverdue ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0)),
                  width: stage.isCompleted ? 1.5 : 1.0,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Interactive Checkbox
                        Transform.scale(
                          scale: 1.1,
                          child: Checkbox(
                            value: stage.isCompleted,
                            activeColor: const Color(0xFF15803D),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                            onChanged: (val) {
                              state.toggleActivityCompletion(stage);
                            },
                          ),
                        ),
                        const SizedBox(width: 6),

                        // Title & Details
                        Expanded(
                          child: InkWell(
                            onTap: () => _showEditActivityModal(context, stage),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  stage.stageName,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    decoration: stage.isCompleted ? TextDecoration.lineThrough : null,
                                    color: stage.isCompleted ? const Color(0xFF64748B) : const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Text(
                                      'Target: ${stage.plannedEndDate.isNotEmpty ? stage.plannedEndDate : "TBD"}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isOverdue ? const Color(0xFFB91C1C) : const Color(0xFF64748B),
                                        fontWeight: isOverdue ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                    if (isOverdue) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                        decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(4)),
                                        child: Text(
                                          '${daysOver}d Overdue',
                                          style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Assigned: ${stage.assignedTo}',
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Status Badge & Menu
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _buildStatusBadge(stage.status, isOverdue),
                            const SizedBox(height: 4),
                            InkWell(
                              onTap: () => _showEditActivityModal(context, stage),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.more_horiz, size: 18, color: Color(0xFF94A3B8)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),

                    // Inline Progress Bar
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: (stage.completionPercent / 100.0).clamp(0.0, 1.0),
                                minHeight: 5,
                                backgroundColor: const Color(0xFFF1F5F9),
                                color: stage.isCompleted ? const Color(0xFF15803D) : const Color(0xFF1D4ED8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${stage.completionPercent}%',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: stage.isCompleted ? const Color(0xFF15803D) : const Color(0xFF1D4ED8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

        // E. DAILY HISTORICAL LOG
        if (historyEvents.isNotEmpty) ...[
          const SizedBox(height: 20),
          const Text('Daily Progress History', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 8),
          ...historyEvents.reversed.take(5).map((ev) {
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
                  radius: 16,
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: Icon(ev.photoUrl != null ? Icons.photo_camera : Icons.update, size: 16, color: const Color(0xFF1D4ED8)),
                ),
                title: Text(ev.stageName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                subtitle: Text(ev.evidence ?? '${ev.percentBefore}% ➔ ${ev.percentAfter}%', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                trailing: Text('${ev.percentAfter}%', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8), fontSize: 13)),
              ),
            );
          }),
        ],
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildCountChip(String label, int count, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textColor),
      ),
    );
  }

  Widget _buildStatusBadge(String status, bool isOverdue) {
    if (status == 'completed') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(4)),
        child: const Text('Completed', style: TextStyle(color: Color(0xFF15803D), fontSize: 10, fontWeight: FontWeight.bold)),
      );
    }
    if (status == 'delayed' || isOverdue) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xFFFEE2E2), borderRadius: BorderRadius.circular(4)),
        child: const Text('Delayed', style: TextStyle(color: Color(0xFFB91C1C), fontSize: 10, fontWeight: FontWeight.bold)),
      );
    }
    if (status == 'at_risk') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xFFFEF3C7), borderRadius: BorderRadius.circular(4)),
        child: const Text('At Risk', style: TextStyle(color: Color(0xFFB45309), fontSize: 10, fontWeight: FontWeight.bold)),
      );
    }
    if (status == 'in_progress') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xFFDBEAFE), borderRadius: BorderRadius.circular(4)),
        child: const Text('In Progress', style: TextStyle(color: Color(0xFF1D4ED8), fontSize: 10, fontWeight: FontWeight.bold)),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(4)),
      child: const Text('Pending', style: TextStyle(color: Color(0xFF64748B), fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }

  // --- CAMERA ACTION HELPERS ---

  Future<void> _captureSitePhotoDirect() async {
    final photoPath = await NativeDeviceService.instance.openCamera();
    if (photoPath != null && mounted) {
      final state = Provider.of<AppState>(context, listen: false);
      final res = await ImageClassifierService.instance.classifyImage(
        photoUrlOrPath: photoPath,
        hintScenario: widget.site.name,
      );
      state.addInspectionPhotoDirect(
        siteId: widget.site.id,
        photoPath: photoPath,
        title: 'AI Vision: ${res.label}',
        notes: 'Identified ${res.label} with ${(res.confidence * 100).toInt()}% confidence.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF15803D),
          content: Text('📸 Photo saved! AI: ${res.label}'),
        ),
      );
    }
  }

  Future<void> _uploadSitePhotoDirect() async {
    final photoPath = await NativeDeviceService.instance.pickFile();
    if (photoPath != null && mounted) {
      final state = Provider.of<AppState>(context, listen: false);
      final res = await ImageClassifierService.instance.classifyImage(
        photoUrlOrPath: photoPath,
        hintScenario: widget.site.name,
      );
      state.addInspectionPhotoDirect(
        siteId: widget.site.id,
        photoPath: photoPath,
        title: 'Uploaded: ${res.label}',
        notes: 'Photo uploaded by supervisor. Classified as ${res.label}.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF15803D),
          content: Text('📁 Photo uploaded and saved!'),
        ),
      );
    }
  }

  // --- 2. MATERIALS TAB ---
  Widget _buildMaterialsTab(List<MaterialModel> materials) {
    final totalMaterialCost = materials.fold(0.0, (s, m) => s + m.cost);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // A. Summary Header Card (High Contrast Eye-Catching Gradient)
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
                color: const Color(0xFF1E3A8A).withOpacity(0.35),
                blurRadius: 8,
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
                    child: const Text('TOTAL MATERIAL SPEND', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)),
                  ),
                  const SizedBox(height: 8),
                  Text('₹${totalMaterialCost.toStringAsFixed(0)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text('${materials.length} deliveries / items logged', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.inventory_2_rounded, color: Colors.white, size: 28),
              ),
            ],
          ),
        ),

        // B. Single Clean Option: Manual Entry (Floating Mic handles voice)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1D4ED8),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: _showAddMaterialDialog,
            icon: const Icon(Icons.edit_note, size: 20),
            label: const Text('✍️ Manual Entry', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 16),

        // C. Materials List
        const Text('Materials Received & Used', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        if (materials.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('No material records logged yet.')),
          )
        else
          ...materials.map((m) {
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
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: const Icon(Icons.inventory_2, color: Color(0xFF1D4ED8), size: 16),
                ),
                title: Text(
                  m.item.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                ),
                subtitle: Text('${m.quantity} ${m.unit} • ${m.supplier.isNotEmpty ? m.supplier : "Supplier"} • ${m.date}'),
                trailing: Text(
                  '₹${m.cost.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1D4ED8)),
                ),
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
    );
  }

  void _showAddMaterialDialog() {
    final itemCtrl = TextEditingController(text: 'Cement');
    final qtyCtrl = TextEditingController(text: '20');
    final unitCtrl = TextEditingController(text: 'bag');
    final costCtrl = TextEditingController(text: '7600');
    final supplierCtrl = TextEditingController(text: 'UltraTech Depot');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Log Material Entry', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: itemCtrl, decoration: const InputDecoration(labelText: 'Material Name (e.g. Cement, Sand, Steel)')),
              TextField(controller: qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Quantity')),
              TextField(controller: unitCtrl, decoration: const InputDecoration(labelText: 'Unit (bag, truck, kg, pieces)')),
              TextField(controller: costCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Cost (₹)')),
              TextField(controller: supplierCtrl, decoration: const InputDecoration(labelText: 'Supplier / Dealer')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1D4ED8), foregroundColor: Colors.white),
            onPressed: () {
              final state = Provider.of<AppState>(context, listen: false);
              state.addMaterialDirect(
                siteId: widget.site.id,
                item: itemCtrl.text.trim(),
                quantity: double.tryParse(qtyCtrl.text.trim()) ?? 1.0,
                unit: unitCtrl.text.trim(),
                cost: double.tryParse(costCtrl.text.trim()) ?? 0.0,
                supplier: supplierCtrl.text.trim(),
              );
              Navigator.pop(ctx);
            },
            child: const Text('Save Material'),
          ),
        ],
      ),
    );
  }

  // --- 3. LABOUR TAB ---
  Widget _buildLabourTab(List<LabourAttendanceModel> labour) {
    final totalLabourCost = labour.fold(0.0, (s, l) => s + (l.count * l.wageRate));
    final totalWorkers = labour.fold(0, (s, l) => s + l.count);
    final mistriCount = labour.where((l) => l.trade.toLowerCase().contains('mistri')).fold(0, (s, l) => s + l.count);
    final helperCount = labour.where((l) => !l.trade.toLowerCase().contains('mistri')).fold(0, (s, l) => s + l.count);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // A. Summary Header Card (High Contrast Eye-Catching Emerald Gradient)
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
                color: const Color(0xFF065F46).withOpacity(0.35),
                blurRadius: 8,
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
                  Text('₹${totalLabourCost.toStringAsFixed(0)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text('$totalWorkers Workers ($mistriCount Mistri, $helperCount Helper)', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.groups_rounded, color: Colors.white, size: 28),
              ),
            ],
          ),
        ),

        // B. Single Clean Option: Manual Entry (Floating Mic handles voice)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF15803D),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: _showAddLabourDialog,
            icon: const Icon(Icons.edit_note, size: 20),
            label: const Text('✍️ Manual Entry', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 16),

        // C. Labour Roster List
        const Text('Daily Labour Attendance Roster', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        if (labour.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('No labour logs recorded yet.')),
          )
        else
          ...labour.map((l) {
            final payout = l.count * l.wageRate;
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
                  backgroundColor: const Color(0xFFDCFCE7),
                  child: const Icon(Icons.person, color: Color(0xFF15803D), size: 16),
                ),
                title: Text(
                  '${l.count} ${l.trade.toUpperCase()}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                ),
                subtitle: Text('Wage Rate: ₹${l.wageRate.toStringAsFixed(0)}/day • Date: ${l.date}'),
                trailing: Text(
                  '₹${payout.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF15803D)),
                ),
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
    );
  }

  void _showAddLabourDialog() {
    final tradeCtrl = TextEditingController(text: 'mistri');
    final countCtrl = TextEditingController(text: '6');
    final wageCtrl = TextEditingController(text: '900');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Log Labour Attendance', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: tradeCtrl, decoration: const InputDecoration(labelText: 'Trade (mistri, helper, mason, electrician)')),
            TextField(controller: countCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Worker Count')),
            TextField(controller: wageCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Wage Rate (₹/day)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF15803D), foregroundColor: Colors.white),
            onPressed: () {
              final state = Provider.of<AppState>(context, listen: false);
              state.addLabourDirect(
                siteId: widget.site.id,
                trade: tradeCtrl.text.trim(),
                count: int.tryParse(countCtrl.text.trim()) ?? 1,
                wageRate: double.tryParse(wageCtrl.text.trim()) ?? 800.0,
              );
              Navigator.pop(ctx);
            },
            child: const Text('Save Labour'),
          ),
        ],
      ),
    );
  }

  // --- 4. EXPENSES TAB ---
  Widget _buildExpensesTab(List<ExpenseModel> expenses) {
    final totalExpenses = expenses.fold(0.0, (s, e) => s + e.amount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // A. Summary Header Card (High Contrast Eye-Catching Sunset Orange Gradient)
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF9A3412), Color(0xFFEA580C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF9A3412).withOpacity(0.35),
                blurRadius: 8,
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
                    child: const Text('DIRECT EXPENSES TOTAL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)),
                  ),
                  const SizedBox(height: 8),
                  Text('₹${totalExpenses.toStringAsFixed(0)}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 2),
                  Text('${expenses.length} petty cash transactions', style: const TextStyle(fontSize: 11, color: Colors.white70)),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.receipt_long_rounded, color: Colors.white, size: 28),
              ),
            ],
          ),
        ),

        // B. Single Clean Option: Manual Entry (Floating Mic handles voice)
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEA580C),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              elevation: 0,
            ),
            onPressed: _showAddExpenseDialog,
            icon: const Icon(Icons.edit_note, size: 20),
            label: const Text('✍️ Manual Entry', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        ),
        const SizedBox(height: 16),

        // C. Expenses List
        const Text('Direct Site Expenses', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 8),
        if (expenses.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('No expenses recorded yet.')),
          )
        else
          ...expenses.map((e) {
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
                  backgroundColor: const Color(0xFFFFEDD5),
                  child: const Icon(Icons.receipt, color: Color(0xFFEA580C), size: 16),
                ),
                title: Text(
                  e.payee,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                ),
                subtitle: Text('${e.category.toUpperCase()} • ${e.description.isNotEmpty ? e.description : "Expense"} • ${e.date}'),
                trailing: Text(
                  '₹${e.amount.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFEA580C)),
                ),
              ),
            );
          }),
        const SizedBox(height: 40),
      ],
    );
  }

  void _showAddExpenseDialog() {
    final payeeCtrl = TextEditingController(text: 'Raju (Snacks & Refreshment)');
    final amtCtrl = TextEditingController(text: '800');
    final descCtrl = TextEditingController(text: 'Worker refreshments & chai');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('Record Direct Expense', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: payeeCtrl, decoration: const InputDecoration(labelText: 'Payee / Purpose (e.g. Chai, Diesel)')),
            TextField(controller: amtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₹)')),
            TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEA580C), foregroundColor: Colors.white),
            onPressed: () {
              final state = Provider.of<AppState>(context, listen: false);
              state.addExpenseDirect(
                siteId: widget.site.id,
                category: 'site',
                amount: double.tryParse(amtCtrl.text.trim()) ?? 0.0,
                description: descCtrl.text.trim(),
                payee: payeeCtrl.text.trim(),
              );
              Navigator.pop(ctx);
            },
            child: const Text('Save Expense'),
          ),
        ],
      ),
    );
  }

  // --- 5. SITE PHOTOS TAB ---
  Widget _buildPhotosTab(List<ProgressUpdateModel> photoUpdates) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Camera Action Card
        Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFBFDBFE)),
          ),
          color: const Color(0xFFEFF6FF),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.camera_alt, color: Color(0xFF1D4ED8), size: 22),
                    SizedBox(width: 8),
                    Text('AI Site Inspection Camera', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                  ],
                ),
                const SizedBox(height: 6),
                const Text('Capture photos on-site with AI vision classification for work verification.', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1D4ED8),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        onPressed: _captureSitePhotoDirect,
                        icon: const Icon(Icons.camera, size: 18),
                        label: const Text('Capture Photo', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF1D4ED8)),
                          foregroundColor: const Color(0xFF1D4ED8),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _uploadSitePhotoDirect,
                        icon: const Icon(Icons.photo_library, size: 18),
                        label: const Text('Gallery Upload', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Photo Gallery Feed
        const Text('Recent Site Inspection Photos', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 10),
        if (photoUpdates.isEmpty)
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE2E8F0))),
            child: const Center(
              child: Column(
                children: [
                  Icon(Icons.photo_library_outlined, size: 40, color: Color(0xFF94A3B8)),
                  SizedBox(height: 8),
                  Text('No site photos uploaded yet.', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                  Text('Use the camera button above to take real-time photos.', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                ],
              ),
            ),
          )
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
                        ? Image.file(File(p.photoUrl!), height: 200, width: double.infinity, fit: BoxFit.cover)
                        : Container(
                            height: 140,
                            color: const Color(0xFFF1F5F9),
                            child: const Center(child: Icon(Icons.image, size: 40, color: Color(0xFF94A3B8))),
                          ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.milestone, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A))),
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

  // --- 6. CALLING TAB ---
  Widget _buildCallingTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildContactCard('Vikram Malhotra', 'Main Contractor & Structural Lead', '+919876543210'),
        _buildContactCard('Raju Sharma', 'Head Mason (Mistri Lead)', '+919811122233'),
        _buildContactCard('UltraTech Cement Depot', 'Material Supplier', '+911122334455'),
        _buildContactCard('Electrical Subcontractor', 'Plumbing & Electrical Lead', '+919988776655'),
      ],
    );
  }

  Widget _buildContactCard(String name, String role, String phone) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFE2E8F0))),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFDBEAFE),
          child: const Icon(Icons.person, color: Color(0xFF1D4ED8), size: 18),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        subtitle: Text(role, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
        trailing: IconButton(
          icon: const Icon(Icons.phone, color: Color(0xFF15803D), size: 20),
          onPressed: () => NativeDeviceService.instance.makePhoneCall(phone),
        ),
      ),
    );
  }
}
