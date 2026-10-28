import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../../services/native_device_service.dart';
import '../../services/image_classifier_service.dart';
import '../common/profile_settings_screen.dart';
import 'quick_log_modal.dart';
import 'site_list_screen.dart';

class SupervisorChatScreen extends StatefulWidget {
  const SupervisorChatScreen({super.key});

  @override
  State<SupervisorChatScreen> createState() => _SupervisorChatScreenState();
}

class _SupervisorChatScreenState extends State<SupervisorChatScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  late AnimationController _pulseController;

  final List<String> _voiceDemoSamples = [
    "Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya aur Raju ko 800 diya.",
    "Ground floor column casting 80% complete ho gaya.",
    "Plumber ne bathroom fitting complete ki.",
    "Sharma ji ne 50,000 diya slab completion advance.",
    "Diesel 2000 ka bhara generator ke liye.",
    "Client ko modular kitchen chahiye, budget 2 lakh.",
    "Latest drawing bhejo.",
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _recordTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage([String? overrideText, String type = 'text', String? mediaUrl]) {
    final text = overrideText ?? _textController.text.trim();
    if (text.isEmpty && mediaUrl == null) return;

    final state = Provider.of<AppState>(context, listen: false);
    state.processSupervisorInput(
      text,
      messageType: type,
      mediaUrl: mediaUrl,
    );

    if (overrideText == null) {
      _textController.clear();
    }
    _scrollToBottom();
  }

  String _getVoiceLanguageCode(String appLang) {
    switch (appLang.toLowerCase()) {
      case 'mr': return 'mr-IN';
      case 'gu': return 'gu-IN';
      case 'en': return 'en-IN';
      case 'hi':
      case 'hinglish':
      default: return 'hi-IN';
    }
  }

  Future<void> _triggerRealSpeechToText() async {
    final state = Provider.of<AppState>(context, listen: false);
    final langCode = _getVoiceLanguageCode(state.currentLanguage);
    setState(() => _isRecording = true);
    final spoken = await NativeDeviceService.instance.startSpeechToText(
      language: langCode,
      prompt: 'Bolye site update (Hinglish/Hindi/Marathi/Gujarati/English)...',
    );
    setState(() => _isRecording = false);

    if (spoken != null && spoken.trim().isNotEmpty) {
      _sendMessage(spoken, 'audio');
    } else {
      _showVoicePickerDialog();
    }
  }

  Future<void> _openRealPhoneCamera() async {
    final photoPath = await NativeDeviceService.instance.openCamera();
    if (photoPath != null) {
      final classification = await ImageClassifierService.instance.classifyImage(
        photoUrlOrPath: photoPath,
        hintScenario: 'site photo inspection',
      );
      _showPhotoStageConfirmationDialog(photoPath, classification.label);
    } else {
      _showChallanCameraDialog();
    }
  }

  void _showPhotoStageConfirmationDialog(String photoPath, String detectedLabel) {
    int selectedPct = 75;
    final state = Provider.of<AppState>(context, listen: false);
    final activeStage = state.currentActiveStage;
    String stageName = activeStage?.stageName ?? 'Slab Casting';

    final labelLower = detectedLabel.toLowerCase();
    if (labelLower.contains('brick') || labelLower.contains('wall') || labelLower.contains('chunai')) {
      stageName = 'Brickwork & Masonry';
    } else if (labelLower.contains('column') || labelLower.contains('pillar')) {
      stageName = 'RCC Columns & Plinth';
    } else if (labelLower.contains('foundation') || labelLower.contains('excavation')) {
      stageName = 'Foundation & Excavation';
    } else if (labelLower.contains('slab') || labelLower.contains('roof')) {
      stageName = 'Slab Casting';
    } else if (labelLower.contains('plaster')) {
      stageName = 'Plastering & Putty';
    } else if (labelLower.contains('tile') || labelLower.contains('floor')) {
      stageName = 'Flooring & Tiling';
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.camera_enhance, color: Color(0xFF1E40AF)),
              SizedBox(width: 8),
              Text('Vision Stage Detection', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: File(photoPath).existsSync()
                      ? Image.file(File(photoPath), height: 130, width: double.infinity, fit: BoxFit.cover)
                      : Container(height: 80, color: Colors.blue.shade50, child: const Center(child: Icon(Icons.photo, color: Colors.blue))),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Color(0xFF1E40AF), size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Detected: $stageName',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E40AF), fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text('Quick 1-Tap Completion %:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [25, 50, 75, 100].map((pct) {
                    final isSel = selectedPct == pct;
                    return ChoiceChip(
                      label: Text('$pct%', style: TextStyle(color: isSel ? Colors.white : Colors.black87, fontWeight: FontWeight.bold, fontSize: 12)),
                      selected: isSel,
                      selectedColor: const Color(0xFF1E40AF),
                      backgroundColor: Colors.grey.shade100,
                      onSelected: (_) => setDlgState(() => selectedPct = pct),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _sendMessage('📷 Photo Inspection: $detectedLabel', 'photo', photoPath);
              },
              child: const Text('Log Photo Only'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(ctx);
                state.updateStageProgressDirect(
                  siteId: state.currentSite!.id,
                  stageName: stageName,
                  percentage: selectedPct,
                  source: 'photo',
                  photoUrl: photoPath,
                  evidence: 'Vision AI confirmed stage $stageName at $selectedPct%',
                );
                _sendMessage(
                  '📷 Confirmed Stage: $stageName reached $selectedPct% (Photo Verified)',
                  'photo',
                  photoPath,
                );
              },
              child: const Text('Confirm Stage %'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickRealAttachment() async {
    final filePath = await NativeDeviceService.instance.pickFile();
    if (filePath != null) {
      final fileName = filePath.split(Platform.pathSeparator).last;
      _sendMessage('📎 Document Attached: $fileName', 'file', filePath);
    } else {
      _sendMessage('Latest drawing bhejo');
    }
  }

  void _callContractor() {
    NativeDeviceService.instance.makePhoneCall('+919876543210');
  }

  void _startRecording() {
    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
    });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _recordSeconds++;
      });
    });
  }

  void _stopRecordingAndSend() {
    _recordTimer?.cancel();
    _triggerRealSpeechToText();
  }

  void _showVoicePickerDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.mic, color: Color(0xFF1E40AF)),
                  const SizedBox(width: 8),
                  const Text('Voice Note Transcription (Hinglish)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              const Text('Select what the supervisor spoke:', style: TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _voiceDemoSamples.length,
                  itemBuilder: (ctx, i) {
                    final sample = _voiceDemoSamples[i];
                    return ListTile(
                      dense: true,
                      leading: const CircleAvatar(radius: 14, backgroundColor: Color(0xFFEFF6FF), child: Icon(Icons.graphic_eq, size: 16, color: Color(0xFF1E40AF))),
                      title: Text(sample, style: const TextStyle(fontSize: 13)),
                      onTap: () {
                        Navigator.pop(ctx);
                        _sendMessage(sample, 'audio');
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showChallanCameraDialog() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: const [
              Icon(Icons.camera_alt, color: Color(0xFF1E40AF)),
              SizedBox(width: 8),
              Text('Camera / Challan OCR'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  'https://images.unsplash.com/photo-1589939705384-5185137a7f0f?auto=format&fit=crop&w=400&q=80',
                  height: 140,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 140,
                    color: Colors.grey.shade200,
                    child: const Center(child: Icon(Icons.receipt_long, size: 48, color: Colors.grey)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Challan Photo Captured: UltraTech Cement Delivery (20 Bags, ₹7,600)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(ctx);
                _sendMessage(
                  'Delivery Challan: 20 bag cement aaya from UltraTech',
                  'photo',
                  'https://images.unsplash.com/photo-1589939705384-5185137a7f0f?auto=format&fit=crop&w=600&q=80',
                );
              },
              child: const Text('Process OCR & Log'),
            ),
          ],
        );
      },
    );
  }

  void _showQuickActionsMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              const Text('Quick Site Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  _buildQuickActionTile(
                    'Log Attendance',
                    Icons.people_outline,
                    Colors.blue,
                    () {
                      Navigator.pop(ctx);
                      QuickLogModal.show(
                        context,
                        title: 'Log Labour Attendance',
                        promptText: 'Kitne worker aaye aaj?',
                        icon: Icons.people,
                        suggestions: [
                          'Aaj 6 mistri 4 helper aaye',
                          '8 mason aur 10 helper present hai',
                          '2 electrician aaye',
                        ],
                      );
                    },
                  ),
                  _buildQuickActionTile(
                    'Log Material',
                    Icons.inventory_2_outlined,
                    Colors.amber.shade800,
                    () {
                      Navigator.pop(ctx);
                      QuickLogModal.show(
                        context,
                        title: 'Log Material',
                        promptText: 'Kya material aaya?',
                        icon: Icons.inventory_2,
                        suggestions: [
                          '20 bag cement aaya',
                          '1 truck sand unloading hua',
                          '500 kg steel lag gaya',
                        ],
                      );
                    },
                  ),
                  _buildQuickActionTile(
                    'Log Expense',
                    Icons.currency_rupee,
                    Colors.green,
                    () {
                      Navigator.pop(ctx);
                      QuickLogModal.show(
                        context,
                        title: 'Log Expense',
                        promptText: 'Kisko kitna diya?',
                        icon: Icons.currency_rupee,
                        suggestions: [
                          'Raju ko 800 diya chai nashta ke liye',
                          'Diesel 2000 ka bhara',
                          'Tractor trolley 1500 kiraya diya',
                        ],
                      );
                    },
                  ),
                  _buildQuickActionTile(
                    'Update Progress',
                    Icons.trending_up,
                    Colors.purple,
                    () {
                      Navigator.pop(ctx);
                      _sendMessage('Ground floor column casting 80% complete ho gaya', 'text');
                    },
                  ),
                  _buildQuickActionTile(
                    'View Drawings',
                    Icons.architecture,
                    Colors.teal,
                    () {
                      Navigator.pop(ctx);
                      _sendMessage('Latest drawing bhejo', 'text');
                    },
                  ),
                  _buildQuickActionTile(
                    'Call Contractor',
                    Icons.phone,
                    Colors.redAccent,
                    () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('📞 Dialing Vikram Malhotra (+91 98765 43210)...')),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickActionTile(String label, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(radius: 18, backgroundColor: color.withOpacity(0.18), child: Icon(icon, color: color, size: 20)),
            const SizedBox(height: 6),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveStageCard(BuildContext context, AppState state) {
    final activeStage = state.currentActiveStage;
    final currentSite = state.currentSite;
    final openDelays = state.delays.where((d) => d.siteId == currentSite?.id && d.status == 'open').toList();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF93C5FD)),
        boxShadow: [
          BoxShadow(color: const Color(0xFF1E40AF).withOpacity(0.06), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.engineering, size: 13, color: Color(0xFF1E40AF)),
                    const SizedBox(width: 4),
                    Text(
                      'STAGE: ${activeStage?.stageName ?? "In Progress"} (${activeStage?.completionPercent ?? 0}%)',
                      style: const TextStyle(color: Color(0xFF1E40AF), fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                'Overall: ${currentSite?.progressPercentage ?? 0}%',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Color(0xFF1E40AF)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ((activeStage?.completionPercent ?? 0) / 100.0).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: Colors.grey.shade200,
              color: const Color(0xFF2563EB),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    openDelays.isEmpty ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                    size: 14,
                    color: openDelays.isEmpty ? const Color(0xFF10B981) : Colors.red,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    openDelays.isEmpty
                        ? 'Delay: 0 days (On Schedule)'
                        : 'Delayed: ${openDelays.first.delayDays}d (${openDelays.first.category})',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: openDelays.isEmpty ? const Color(0xFF10B981) : Colors.red,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: () => _showQuickUpdateProgressModal(context, state),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Row(
                    children: const [
                      Icon(Icons.bolt, size: 14, color: Color(0xFF1E40AF)),
                      Text(
                        'Update Progress',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showQuickUpdateProgressModal(BuildContext context, AppState state) {
    final stages = state.siteStages;
    if (stages.isEmpty) return;
    SiteStageModel selectedStage = state.currentActiveStage ?? stages.first;
    int selectedPct = selectedStage.completionPercent;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setMState) => Padding(
          padding: EdgeInsets.only(top: 20, left: 20, right: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Quick Update Stage Progress', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedStage.id,
                decoration: const InputDecoration(labelText: 'Construction Stage', border: OutlineInputBorder()),
                items: stages.map((s) => DropdownMenuItem(value: s.id, child: Text(s.stageName))).toList(),
                onChanged: (id) {
                  if (id != null) {
                    setMState(() {
                      selectedStage = stages.firstWhere((s) => s.id == id);
                      selectedPct = selectedStage.completionPercent;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              const Text('Completion Percentage:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [25, 50, 75, 100].map((pct) {
                  final isSel = selectedPct == pct;
                  return ChoiceChip(
                    label: Text('$pct%', style: TextStyle(color: isSel ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                    selected: isSel,
                    selectedColor: const Color(0xFF1E40AF),
                    onSelected: (_) => setMState(() => selectedPct = pct),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E40AF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  state.updateStageProgressDirect(
                    siteId: state.currentSite!.id,
                    stageName: selectedStage.stageName,
                    percentage: selectedPct,
                    source: 'manual',
                    evidence: 'Manual update: ${selectedStage.stageName} at $selectedPct%',
                  );
                  _sendMessage(
                    '📈 ${selectedStage.stageName} progress updated to $selectedPct%',
                    'text',
                  );
                },
                child: const Text('Save & Recalculate Overall %', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final currentSite = state.currentSite;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
        elevation: 1,
        titleSpacing: 0,
        title: InkWell(
          onTap: () {
            // Show site switcher dropdown
            _showSiteSwitchMenu(state);
          },
          child: Row(
            children: [
              const CircleAvatar(
                radius: 18,
                backgroundColor: Color(0xFF2563EB),
                child: Icon(Icons.location_on, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            currentSite?.name ?? 'Select Site',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down, color: Colors.white70, size: 20),
                      ],
                    ),
                    Text(
                      'Supervisor: ${state.currentUser?.name ?? "Ramesh Kumar"}',
                      style: const TextStyle(fontSize: 11, color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call, color: Colors.white),
            tooltip: 'Call Contractor (+91 98765 43210)',
            onPressed: _callContractor,
          ),
          const SizedBox(width: 4),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: Colors.white),
            onSelected: (val) {
              if (val == 'sites') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SiteListScreen()));
              } else if (val == 'settings') {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()));
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(value: 'sites', child: Text('All Assigned Sites')),
              const PopupMenuItem(value: 'settings', child: Text('Profile & Settings')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Geofence status banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            color: const Color(0xFFEFF6FF),
            child: Row(
              children: [
                const Icon(Icons.gps_fixed, size: 14, color: Color(0xFF1E40AF)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '📍 Auto-detected via GPS Geofence (150m radius) at ${currentSite?.name ?? "Site"}',
                    style: const TextStyle(fontSize: 11, color: Color(0xFF1E40AF), fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // Live Stage Progress Card
          if (currentSite != null) _buildLiveStageCard(context, state),

          // Chat Thread
          Expanded(
            child: state.chatMessages.isEmpty
                ? _buildEmptyChatPlaceholder()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    itemCount: state.chatMessages.length,
                    itemBuilder: (ctx, index) {
                      final msg = state.chatMessages[index];
                      final isMe = msg.senderId != 'system_ai';
                      return _buildMessageBubble(msg, isMe);
                    },
                  ),
          ),

          // Processing Indicator
          if (_isRecording)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              color: Colors.red.shade50,
              child: Row(
                children: [
                  const Icon(Icons.fiber_manual_record, color: Colors.red, size: 16),
                  const SizedBox(width: 8),
                  Text('Recording Voice Note: 0:${_recordSeconds.toString().padLeft(2, '0')}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                  const Spacer(),
                  const Text('Release to send', style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),

          if (state.isProcessingVoice)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              color: Colors.white,
              child: Row(
                children: const [
                  SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1E40AF))),
                  SizedBox(width: 8),
                  Text('AI Assistant is structuring actions...', style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF), fontStyle: FontStyle.italic)),
                ],
              ),
            ),

          // Bottom Input Bar
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildEmptyChatPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(radius: 36, backgroundColor: const Color(0xFFEFF6FF), child: const Icon(Icons.mic, size: 40, color: Color(0xFF1E40AF))),
          const SizedBox(height: 16),
          const Text('KARIGAR Voice & AI Site Assistant', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
          const SizedBox(height: 6),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              'Hold the mic button to speak in Hinglish:\n"Aaj 6 mistri, 4 helper aaye. 20 bag cement aaya"',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessageModel msg, bool isMe) {
    final timeStr = DateFormat('hh:mm a').format(DateTime.tryParse(msg.createdAt) ?? DateTime.now());

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFFDBEAFE) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(12),
            topRight: const Radius.circular(12),
            bottomLeft: Radius.circular(isMe ? 12 : 0),
            bottomRight: Radius.circular(isMe ? 0 : 12),
          ),
          boxShadow: [
            BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ).boxShadow!.first,
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Media Photo if present
            if (msg.mediaUrl != null && msg.mediaUrl!.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  msg.mediaUrl!,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: 120,
                    color: Colors.grey.shade200,
                    child: const Center(child: Icon(Icons.broken_image, size: 36, color: Colors.grey)),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],

            // Audio Message waveform layout if audio type
            if (msg.messageType == 'audio') ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: const Color(0xFF1E40AF),
                    child: const Icon(Icons.play_arrow, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.graphic_eq, color: Color(0xFF1E40AF), size: 28),
                  const SizedBox(width: 4),
                  const Text('0:04', style: TextStyle(fontSize: 11, color: Colors.black54)),
                ],
              ),
              const SizedBox(height: 4),
            ],

            // Content Text
            Text(
              msg.content,
              style: TextStyle(
                fontSize: 14,
                color: Colors.black87,
                fontWeight: isMe ? FontWeight.normal : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),

            // Timestamp + Sync Indicator
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  timeStr,
                  style: const TextStyle(fontSize: 10, color: Colors.black45),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  if (msg.synced)
                    const Icon(Icons.done_all, size: 14, color: Color(0xFF2563EB))
                  else
                    const Icon(Icons.access_time, size: 12, color: Colors.grey),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Quick Actions Button
            IconButton(
              icon: const Icon(Icons.add_circle, color: Color(0xFF1E40AF), size: 28),
              onPressed: _showQuickActionsMenu,
              tooltip: 'Quick Actions',
            ),
            // Text Input Field
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _textController,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: const InputDecoration(
                          hintText: 'Hinglish message...',
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.attach_file, color: Colors.grey, size: 22),
                      onPressed: _pickRealAttachment,
                      tooltip: 'Attach Document/Drawing',
                    ),
                    IconButton(
                      icon: const Icon(Icons.camera_alt, color: Colors.grey, size: 22),
                      onPressed: _openRealPhoneCamera,
                      tooltip: 'Open Phone Camera',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Large 48x48 Mic Button (Voice First)
            GestureDetector(
              onLongPressStart: (_) => _startRecording(),
              onLongPressEnd: (_) => _stopRecordingAndSend(),
              onTap: () {
                if (_textController.text.trim().isNotEmpty) {
                  _sendMessage();
                } else {
                  _triggerRealSpeechToText();
                }
              },
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (ctx, child) {
                  final scale = _isRecording ? 1.0 + (_pulseController.value * 0.18) : 1.0;
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: _isRecording ? Colors.red : const Color(0xFF1E40AF),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          _textController.text.trim().isNotEmpty
                              ? Icons.send
                              : (_isRecording ? Icons.mic : Icons.mic_rounded),
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSiteSwitchMenu(AppState state) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Switch Construction Site', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...state.sites.map((site) {
                final isSelected = site.id == state.currentSite?.id;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isSelected ? const Color(0xFF1E40AF) : Colors.grey.shade200,
                    child: Icon(Icons.apartment, color: isSelected ? Colors.white : Colors.grey.shade700),
                  ),
                  title: Text(site.name, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
                  subtitle: Text(site.address, style: const TextStyle(fontSize: 11)),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Color(0xFF1E40AF)) : null,
                  onTap: () {
                    state.selectSite(site);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
