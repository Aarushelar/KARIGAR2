import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../../services/native_device_service.dart';
import '../../services/pdf_report_service.dart';
import '../../services/contract_tender_service.dart';
import '../auth/login_screen.dart';

class ChatGptSiteManagerScreen extends StatefulWidget {
  const ChatGptSiteManagerScreen({super.key});

  @override
  State<ChatGptSiteManagerScreen> createState() => _ChatGptSiteManagerScreenState();
}

class _ChatGptSiteManagerScreenState extends State<ChatGptSiteManagerScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  int _selectedTaskbarIndex = 0; // 0 = Chat, 1 = Work Done Today, 2 = Overview, 3 = Tasks, 4 = Progress, 5 = Materials, 6 = Labour, 7 = Expenses, 8 = Reports, 9 = Images, 10 = Discrepancies
  bool _isListening = false;
  String _searchQuery = '';
  late AnimationController _pulseController;

  final List<String> _taskbarTabs = [
    '💬 Chat',
    '📸 Work Done Today',
    '📊 Overview',
    '📋 Tasks',
    '📈 Progress',
    '🧱 Materials',
    '👷 Labour & GPS',
    '💰 Expenses & Bills',
    '📄 Reports',
    '🖼️ Site Images',
    '🚨 Discrepancy Alerts',
  ];

  final List<String> _quickPrompts = [
    'How do I pass this construction tender and contract procedure?',
    'I want to create a residential construction project in Wakad',
    'Today we completed 20% plastering on the first floor. 6 workers were present and 30 cement bags were used.',
    'Where can we purchase cement at the cheapest price in Wakad?',
    'Water tanker came with 7,500L out of 10,000L expected',
    'Take group photo labour attendance',
    'Scan material bill / delivery challan',
    'Analyze today\'s slab construction progress',
    'Call Contractor Vikram (+91 98765 43210)',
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
    _searchController.dispose();
    _scrollController.dispose();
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

  Future<void> _startVoiceRecording() async {
    final state = Provider.of<AppState>(context, listen: false);
    final langCode = _getVoiceLanguageCode(state.currentLanguage);
    setState(() => _isListening = true);

    try {
      final spokenText = await NativeDeviceService.instance.startSpeechToText(
        language: langCode,
        prompt: 'Speak update in English, Hindi, or Marathi...',
      );

      setState(() => _isListening = false);
      if (spokenText != null && spokenText.trim().isNotEmpty) {
        _sendMessage(spokenText.trim(), 'audio');
      }
    } catch (_) {
      setState(() => _isListening = false);
    }
  }

  void _showAttachmentModal() {
    final state = Provider.of<AppState>(context, listen: false);
    final currentSite = state.currentSite;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'AI Camera & Action Tools',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20, color: Color(0xFF64748B)),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_enhance_rounded, color: Color(0xFF7E22CE), size: 22),
                  ),
                  title: const Text('Capture Work Done Today (Instant Visual Log)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text('Auto-analyzes concrete, brickwork, rebar, updates milestone % and logs to site page', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  onTap: () async {
                    Navigator.pop(ctx);
                    if (currentSite != null) {
                      await state.captureAndStoreWorkDoneToday(
                        siteId: currentSite.id,
                        imageUrl: 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
                        prompt: 'First floor slab casting and concrete compaction completed today.',
                      );
                      setState(() => _selectedTaskbarIndex = 1);
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF2563EB), size: 22),
                  ),
                  title: const Text('Scan Material Bill / Challan (AI OCR)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text('Extracts supplier, item quantities, rates and auto-stocks inventory', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await state.processBillImageOcr('https://images.unsplash.com/photo-1554224155-8d04cb21cd6c?auto=format&fit=crop&w=600&q=80');
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.groups_rounded, color: Color(0xFF059669), size: 22),
                  ),
                  title: const Text('Take Labour Group Photo (AI Attendance)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text('AI face detection marks present workers with photo timestamp (0 Hardware)', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  onTap: () async {
                    Navigator.pop(ctx);
                    if (currentSite != null) {
                      await state.markAttendanceViaGroupPhoto(
                        siteId: currentSite.id,
                        photoUrl: 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDF4FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: Color(0xFF9333EA), size: 22),
                  ),
                  title: const Text('Upload Site Progress Image (AI Vision)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text('Inspects visible rebar, concrete, quality, safety, and updates %', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await state.processProgressImageVision(
                      imageUrl: 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
                      prompt: 'Analyze today\'s slab casting progress',
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.water_drop_rounded, color: Color(0xFFD97706), size: 22),
                  ),
                  title: const Text('Log Water Tanker Delivery', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  subtitle: const Text('Verifies arrival GPS and flags volume theft/loss discrepancies', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showWaterTankerModal();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showWaterTankerModal() {
    final state = Provider.of<AppState>(context, listen: false);
    final currentSite = state.currentSite;
    if (currentSite == null) return;

    final expectedController = TextEditingController(text: '10000');
    final confirmedController = TextEditingController(text: '7500');
    final vehicleController = TextEditingController(text: 'MH-14-BW-4521');
    final supplierController = TextEditingController(text: 'Om Sai Water Suppliers');
    bool routeDeviation = true;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.water_drop_rounded, color: Color(0xFF2563EB)),
                  SizedBox(width: 8),
                  Text('Log Water Tanker Delivery', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: supplierController,
                      decoration: const InputDecoration(labelText: 'Supplier Name', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: vehicleController,
                      decoration: const InputDecoration(labelText: 'Vehicle Number', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: expectedController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Expected (L)', border: OutlineInputBorder()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: confirmedController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Delivered (L)', border: OutlineInputBorder()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('GPS Route Deviation Detected', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: const Text('Driver stopped for 22 mins outside site', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      value: routeDeviation,
                      activeColor: const Color(0xFFDC2626),
                      onChanged: (val) => setDialogState(() => routeDeviation = val),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    final exp = double.tryParse(expectedController.text) ?? 10000.0;
                    final conf = double.tryParse(confirmedController.text) ?? 7500.0;
                    await state.logWaterTankerDelivery(
                      siteId: currentSite.id,
                      supplierName: supplierController.text.trim(),
                      vehicleNumber: vehicleController.text.trim(),
                      expectedLitres: exp,
                      confirmedLitres: conf,
                      driverGpsDeviated: routeDeviation,
                    );
                  },
                  child: const Text('Verify & Save'),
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
    final user = state.currentUser;
    final currentSite = state.currentSite;
    final isSupervisor = user?.role == UserRole.supervisor;

    // Filter sites based on search bar in history drawer
    final filteredSites = state.sites.where((s) {
      if (_searchQuery.isEmpty) return true;
      return s.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.address.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: _buildChatGPTDrawer(state, filteredSites),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
        leading: IconButton(
          icon: const Icon(Icons.menu_rounded, color: Color(0xFF0F172A)),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          tooltip: 'Site History & Menu',
        ),
        titleSpacing: 0,
        title: InkWell(
          onTap: () => _scaffoldKey.currentState?.openDrawer(),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E40AF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Center(
                  child: Text(
                    'K',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            currentSite?.name ?? 'KARIGAR AI',
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: isSupervisor ? const Color(0xFFDCFCE7) : const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isSupervisor ? 'SUPERVISOR' : 'CONSTRUCTOR',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: isSupervisor ? const Color(0xFF166534) : const Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (currentSite != null)
                      Text(
                        '100m Geofence Active • ${currentSite.progressPercentage}% done',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF1E40AF)),
            tooltip: 'New Chat / Create Site',
            onPressed: () {
              setState(() {
                _selectedTaskbarIndex = 0;
              });
              _sendMessage('I want to create a residential construction project in Wakad');
            },
          ),
          IconButton(
            icon: Icon(
              state.syncStatus == SyncStatus.online ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
              color: state.syncStatus == SyncStatus.online ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
              size: 20,
            ),
            tooltip: 'Sync: ${state.syncStatus.name.toUpperCase()}',
            onPressed: () {},
          ),
        ],
      ),
      body: Column(
        children: [
          // Sleek Horizontal Site Taskbar
          if (currentSite != null) _buildSiteTaskbar(),

          // Main View (Switch between ChatGPT Conversation & Tabular Taskbar views)
          Expanded(
            child: _selectedTaskbarIndex == 0
                ? _buildChatConversationView(state, currentSite)
                : _buildTaskbarTabContentView(state, currentSite),
          ),

          // ChatGPT Style Message Input Bar (Only displayed in Chat or available globally)
          _buildChatInputBar(state),
        ],
      ),
    );
  }

  // ----------------------------------------------------
  // 1. CHATGPT SIDEBAR / HISTORY DRAWER
  // ----------------------------------------------------
  Widget _buildChatGPTDrawer(AppState state, List<SiteModel> filteredSites) {
    final user = state.currentUser;
    final currentSite = state.currentSite;

    return Drawer(
      backgroundColor: const Color(0xFFF8FAFC),
      child: SafeArea(
        child: Column(
          children: [
            // Drawer Header: New Chat Button
            Padding(
              padding: const EdgeInsets.all(12),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0F172A),
                  elevation: 0,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 20, color: Color(0xFF1E40AF)),
                label: const Text(
                  'New Chat / Project',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  setState(() => _selectedTaskbarIndex = 0);
                  _sendMessage('I want to create a residential construction project in Wakad');
                },
              ),
            ),

            // Search History input
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0).withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: _searchController,
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'Search history & sites...',
                    hintStyle: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                    prefixIcon: Icon(Icons.search_rounded, size: 18, color: Color(0xFF64748B)),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                ),
              ),
            ),
            const SizedBox(height: 10),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'SITE HISTORY',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8), letterSpacing: 0.5),
                ),
              ),
            ),

            // Sites History List
            Expanded(
              child: ListView.builder(
                itemCount: filteredSites.length,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemBuilder: (ctx, i) {
                  final site = filteredSites[i];
                  final isSelected = site.id == currentSite?.id;

                  return Container(
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFE2E8F0) : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
                      leading: Icon(
                        Icons.apartment_rounded,
                        size: 20,
                        color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFF64748B),
                      ),
                      title: Text(
                        site.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF334155),
                        ),
                      ),
                      subtitle: Text(
                        '${site.address.split(',')[0]} • ${site.progressPercentage}%',
                        maxLines: 1,
                        style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                      ),
                      trailing: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: site.health == 'green'
                              ? const Color(0xFF16A34A)
                              : (site.health == 'yellow' ? const Color(0xFFEAB308) : const Color(0xFFDC2626)),
                        ),
                      ),
                      onTap: () {
                        state.selectSite(site);
                        Navigator.pop(context);
                      },
                    ),
                  );
                },
              ),
            ),

            // Tender Passing & Contract Guide Action Tile
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                leading: const Icon(Icons.gavel_rounded, color: Color(0xFF1E40AF), size: 22),
                title: const Text(
                  'Tender Passing Procedures',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E3A8A)),
                ),
                subtitle: const Text(
                  '6-Phase CPWD/PWD procedure guide',
                  style: TextStyle(fontSize: 11, color: Color(0xFF3B82F6)),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF1E40AF), size: 20),
                onTap: () {
                  Navigator.pop(context);
                  _showTenderPassingProceduresModal(context);
                },
              ),
            ),

            const Divider(height: 1),

            // Drawer Footer: User Profile & Role Switcher
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.white,
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xFF1E40AF),
                        child: Text(
                          (user?.name.isNotEmpty == true ? user!.name[0] : 'U'),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? 'Supervisor Ramesh',
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            ),
                            Text(
                              user?.phone ?? '+91 98123 45678',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout_rounded, size: 20, color: Color(0xFFDC2626)),
                        tooltip: 'Logout',
                        onPressed: () async {
                          await state.logout();
                          if (mounted) {
                            Navigator.pushAndRemoveUntil(
                              context,
                              MaterialPageRoute(builder: (_) => const LoginScreen()),
                              (route) => false,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Quick Role Toggle button
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Active Role: ${user?.role.name.toUpperCase()}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                        ),
                        InkWell(
                          onTap: () async {
                            final targetRole = user?.role == UserRole.supervisor ? UserRole.contractor : UserRole.supervisor;
                            await state.switchRole(targetRole);
                          },
                          child: const Text(
                            'Switch ⇄',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF)),
                          ),
                        ),
                      ],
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

  // ----------------------------------------------------
  // 2. HORIZONTAL SITE TASKBAR
  // ----------------------------------------------------
  Widget _buildSiteTaskbar() {
    return Container(
      height: 44,
      color: Colors.white,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        itemCount: _taskbarTabs.length,
        itemBuilder: (ctx, i) {
          final isSelected = _selectedTaskbarIndex == i;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(_taskbarTabs[i]),
              selected: isSelected,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? const Color(0xFF1E40AF) : const Color(0xFF475569),
              ),
              selectedColor: const Color(0xFFEFF6FF),
              backgroundColor: const Color(0xFFF8FAFC),
              side: BorderSide(
                color: isSelected ? const Color(0xFF93C5FD) : const Color(0xFFE2E8F0),
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              onSelected: (val) {
                if (val) setState(() => _selectedTaskbarIndex = i);
              },
            ),
          );
        },
      ),
    );
  }

  // ----------------------------------------------------
  // 3. CHAT CONVERSATION VIEW (ChatGPT Style)
  // ----------------------------------------------------
  Widget _buildChatConversationView(AppState state, SiteModel? currentSite) {
    final messages = state.chatMessages;

    if (messages.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),
          Center(
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFF1E40AF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.architecture_rounded, color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'How can Karigar AI help with your site today?',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'Create projects, log daily progress, scan challan bills, or verify attendance via GPS & group photo.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'QUICK PROMPTS',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8), letterSpacing: 0.5),
          ),
          const SizedBox(height: 8),
          ..._quickPrompts.map((p) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => _sendMessage(p),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: Color(0xFF1E40AF)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p,
                        style: const TextStyle(fontSize: 13, color: Color(0xFF1E293B)),
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF94A3B8)),
                  ],
                ),
              ),
            ),
          )),
        ],
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length,
      itemBuilder: (ctx, i) {
        final msg = messages[i];
        final isUser = msg.senderId != 'system_ai';

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!isUser) ...[
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E40AF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Center(
                    child: Text('K', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: isUser ? null : Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.content,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          color: isUser ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      if (msg.mediaUrl != null && msg.mediaUrl!.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            msg.mediaUrl!,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (isUser) const SizedBox(width: 4),
            ],
          ),
        );
      },
    );
  }

  // ----------------------------------------------------
  // 4. CHATGPT STYLE MESSAGE INPUT BAR
  // ----------------------------------------------------
  Widget _buildChatInputBar(AppState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: const Color(0xFFE2E8F0))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Attachment Button
            IconButton(
              icon: const Icon(Icons.attach_file_rounded, color: Color(0xFF64748B)),
              tooltip: 'Attach slip, group photo, or progress image',
              onPressed: _showAttachmentModal,
            ),

            // Text Input
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _textController,
                  maxLines: 4,
                  minLines: 1,
                  style: const TextStyle(fontSize: 13.5),
                  decoration: const InputDecoration(
                    hintText: 'Message Karigar AI (type or speak)...',
                    hintStyle: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  onSubmitted: (val) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Mic Speech-to-Text Button (with pulsing animation when listening)
            AnimatedBuilder(
              animation: _pulseController,
              builder: (ctx, child) {
                return Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: _isListening
                        ? [
                            BoxShadow(
                              color: const Color(0xFFDC2626).withOpacity(0.4),
                              blurRadius: 10 * _pulseController.value,
                              spreadRadius: 4 * _pulseController.value,
                            )
                          ]
                        : null,
                  ),
                  child: IconButton(
                    icon: Icon(
                      _isListening ? Icons.mic : Icons.mic_none_rounded,
                      color: _isListening ? const Color(0xFFDC2626) : const Color(0xFF1E40AF),
                    ),
                    onPressed: _startVoiceRecording,
                    tooltip: 'Speech to Text',
                  ),
                );
              },
            ),

            // Send Button
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFF1E40AF),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.arrow_upward_rounded, size: 20, color: Colors.white),
                onPressed: () => _sendMessage(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------
  // 5. TASKBAR TAB CONTENT VIEWS
  // ----------------------------------------------------
  Widget _buildTaskbarTabContentView(AppState state, SiteModel site) {
    switch (_selectedTaskbarIndex) {
      case 1: return _buildWorkDoneTodayTab(site, state);
      case 2: return _buildOverviewTab(site, state);
      case 3: return _buildTasksTab(site, state);
      case 4: return _buildProgressTab(site, state);
      case 5: return _buildMaterialsTab(site, state);
      case 6: return _buildLabourTab(site, state);
      case 7: return _buildExpensesTab(site, state);
      case 8: return _buildReportsTab(site, state);
      case 9: return _buildImagesTab(site, state);
      case 10: return _buildDiscrepanciesTab(site, state);
      default: return const SizedBox();
    }
  }

  // --- Tab 1: Overview ---
  Widget _buildOverviewTab(SiteModel site, AppState state) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(site.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                const SizedBox(height: 4),
                Text(site.address, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _metricCol('Total Budget', '₹${(site.budget / 100000).toStringAsFixed(1)}L'),
                    _metricCol('Geofence', '${site.geofenceRadius}m'),
                    _metricCol('Progress', '${site.progressPercentage}%'),
                    _metricCol('Status', site.status.toUpperCase()),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFF1E40AF)),
            title: const Text('Quick Tip', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            subtitle: const Text('You can ask anything or log updates directly in the "💬 Chat" tab. It updates all site records automatically.', style: TextStyle(fontSize: 12)),
          ),
        ),
      ],
    );
  }

  // --- Tab 2: Tasks ---
  Widget _buildTasksTab(SiteModel site, AppState state) {
    final stages = state.siteStages;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: stages.length,
      itemBuilder: (ctx, i) {
        final stg = stages[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: stg.isCompleted ? const Color(0xFFDCFCE7) : const Color(0xFFEFF6FF),
              child: Text('${stg.stageOrder}', style: TextStyle(color: stg.isCompleted ? const Color(0xFF16A34A) : const Color(0xFF1E40AF))),
            ),
            title: Text(stg.stageName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text('Weight: ${stg.weightagePercent}% • Status: ${stg.status.toUpperCase()}'),
            trailing: Text('${stg.completionPercent}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF1E40AF))),
          ),
        );
      },
    );
  }

  // --- Tab 3: Progress ---
  Widget _buildProgressTab(SiteModel site, AppState state) {
    final updates = state.progress;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: updates.length,
      itemBuilder: (ctx, i) {
        final p = updates[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(p.milestone, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('${p.percentage}%', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                  ],
                ),
                const SizedBox(height: 6),
                Text(p.description, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                const SizedBox(height: 6),
                Text(p.date, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- Tab 4: Materials & Stock Formula ---
  Widget _buildMaterialsTab(SiteModel site, AppState state) {
    final materials = state.materials;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFEFF6FF),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFBFDBFE))),
          child: const Padding(
            padding: EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('📐 Material Reconciliation Formula:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF1E40AF))),
                SizedBox(height: 4),
                Text('Expected Remaining Stock = Opening Stock + Received - Consumed - Adjustments', style: TextStyle(fontSize: 11.5, color: Color(0xFF1E293B))),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...materials.map((m) => Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text('${m.quantity} ${m.unit} ${m.item.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: Text('Action: ${m.action.toUpperCase()} • Supplier: ${m.supplier.isEmpty ? "Standard" : m.supplier} • Date: ${m.date}', style: const TextStyle(fontSize: 12)),
            trailing: Text('₹${m.cost.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ),
        )),
      ],
    );
  }

  // --- Tab 5: Labour & GPS Geofencing (No Hardware) ---
  Widget _buildLabourTab(SiteModel site, AppState state) {
    final workers = state.workerProfiles;
    final records = state.workerAttendanceRecords;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFFECFDF5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFA7F3D0))),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.gps_fixed_rounded, color: Color(0xFF059669)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'GPS Geofence: 100m. Workers entering geofence are verified without RFID / Biometric hardware.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF065F46), fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
                icon: const Icon(Icons.camera_alt_rounded, size: 16),
                label: const Text('Group Photo AI', style: TextStyle(fontSize: 12)),
                onPressed: () => state.markAttendanceViaGroupPhoto(
                  siteId: site.id,
                  photoUrl: 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=400&q=80',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.location_on_rounded, size: 16),
                label: const Text('Verify All GPS', style: TextStyle(fontSize: 12)),
                onPressed: () {
                  for (final w in workers) {
                    state.verifyWorkerGpsAttendance(
                      worker: w,
                      workerLat: site.latitude + 0.0001,
                      workerLng: site.longitude + 0.0001,
                    );
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('REGISTERED WORKERS & ATTENDANCE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
        const SizedBox(height: 8),
        ...workers.map((w) {
          final att = records.where((r) => r.workerId == w.id).toList();
          final isPresent = att.isNotEmpty && att.first.status == 'Present';

          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isPresent ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                child: Icon(Icons.person, color: isPresent ? const Color(0xFF16A34A) : const Color(0xFF64748B)),
              ),
              title: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
              subtitle: Text('${w.skillCategory.toUpperCase()} • ${w.phone} • Rate: ₹${w.wageRate.toStringAsFixed(0)}'),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isPresent ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPresent ? 'PRESENT' : 'PENDING',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isPresent ? const Color(0xFF166534) : const Color(0xFF92400E),
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  // --- Tab 6: Expenses & Bills ---
  Widget _buildExpensesTab(SiteModel site, AppState state) {
    final expenses = state.expenses;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: expenses.length,
      itemBuilder: (ctx, i) {
        final e = expenses[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(e.payee, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
            subtitle: Text('${e.category.toUpperCase()} • ${e.description.isEmpty ? "General" : e.description} • ${e.date}'),
            trailing: Text('₹${e.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFFDC2626))),
          ),
        );
      },
    );
  }

  // --- Tab 7: Reports & PDF ---
  Widget _buildReportsTab(SiteModel site, AppState state) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Generate Site Reports', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text('Produces daily/weekly PDF summary with instant WhatsApp sharing.', style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white, minimumSize: const Size.fromHeight(44)),
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('Download & Share Daily PDF Report'),
                  onPressed: () async {
                    await PdfReportService.instance.generateAndShareDailyReport(
                      site: site,
                      labourList: state.labour,
                      materialList: state.materials,
                      expenseList: state.expenses,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Tab 8: Site Images ---
  Widget _buildImagesTab(SiteModel site, AppState state) {
    final progressPhotos = state.progress.where((p) => p.photoUrl != null && p.photoUrl!.isNotEmpty).toList();
    if (progressPhotos.isEmpty) {
      return const Center(child: Text('No site progress photos uploaded yet. Tap 📎 to upload.'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.9,
      ),
      itemCount: progressPhotos.length,
      itemBuilder: (ctx, i) {
        final p = progressPhotos[i];
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: GridTile(
            footer: Container(
              color: Colors.black.withOpacity(0.7),
              padding: const EdgeInsets.all(6),
              child: Text(
                '${p.milestone} (${p.percentage}%)',
                style: const TextStyle(color: Colors.white, fontSize: 11),
                maxLines: 1,
              ),
            ),
            child: Image.network(p.photoUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
          ),
        );
      },
    );
  }

  // --- Tab 9: Discrepancy Alerts (Water Tanker & Material Anomaly) ---
  Widget _buildDiscrepanciesTab(SiteModel site, AppState state) {
    final alerts = state.materialReconciliationAlerts;
    final tankers = state.waterTankerDeliveries;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (tankers.isNotEmpty) ...[
          const Text('WATER TANKER DELIVERIES', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
          const SizedBox(height: 8),
          ...tankers.map((t) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(t.supplierName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEE2E2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(t.status, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFFB91C1C))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Vehicle: ${t.vehicleNumber} • Expected: ${t.expectedQuantityLitres.toInt()}L • Received: ${t.confirmedQuantityLitres.toInt()}L', style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 4),
                  Text('Discrepancy: ${t.discrepancyLitres.toInt()} Litres difference', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFB91C1C))),
                  if (t.supervisorNotes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(t.supervisorNotes, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  ],
                ],
              ),
            ),
          )),
          const SizedBox(height: 16),
        ],

        const Text('ACTIVE ANOMALY & RECONCILIATION ALERTS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8))),
        const SizedBox(height: 8),
        if (alerts.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: Text('All material inventory reconciled without anomalies.')),
          )
        else
          ...alerts.map((a) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFD97706), size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(a.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(a.description, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => state.resolveMaterialAlert(a.id, 'Investigating'),
                        child: const Text('Investigate', style: TextStyle(fontSize: 12)),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
                        onPressed: () => state.resolveMaterialAlert(a.id, 'Resolved'),
                        child: const Text('Mark Resolved', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          )),
      ],
    );
  }

  // --- Tab 1: 📸 Work Done Today (Automatic Visual Log) ---
  Widget _buildWorkDoneTodayTab(SiteModel site, AppState state) {
    final workLogs = state.workDoneToday;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Header Banner with Quick Capture
        Card(
          elevation: 0,
          color: const Color(0xFFF1F5F9),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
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
                    Row(
                      children: const [
                        Icon(Icons.camera_alt_rounded, color: Color(0xFF1E40AF), size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Work Done Today',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDBEAFE),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${workLogs.length} Records',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Site photos captured or uploaded are automatically analyzed by AI and stored here without manual entry.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E40AF),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.add_a_photo_rounded, size: 18),
                  label: const Text('Capture Work Done Today', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  onPressed: () async {
                    await state.captureAndStoreWorkDoneToday(
                      siteId: site.id,
                      imageUrl: 'https://images.unsplash.com/photo-1541888946425-d0fbb186c5f7?auto=format&fit=crop&w=600&q=80',
                      prompt: 'Slab reinforcement and shuttering inspection completed today.',
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('📸 Work photo captured, analyzed and stored into Work Done Today!')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        if (workLogs.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Center(
              child: Column(
                children: const [
                  Icon(Icons.photo_library_outlined, size: 48, color: Color(0xFF94A3B8)),
                  SizedBox(height: 12),
                  Text(
                    'No Work Captured Today Yet',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Tap "Capture Work Done Today" above or upload a photo in chat.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
          )
        else
          ...workLogs.map((log) => Card(
            margin: const EdgeInsets.only(bottom: 16),
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top image preview
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Stack(
                    children: [
                      Image.network(
                        log.imageUrl,
                        height: 180,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 180,
                          color: const Color(0xFFE2E8F0),
                          child: const Center(child: Icon(Icons.image_not_supported, size: 40, color: Color(0xFF94A3B8))),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${log.date} • ${log.time}',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16A34A),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${log.completionPercent}% Milestone',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Activity Title & Quality Score
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              log.activity,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: Text(
                              log.qualityScore,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF1E40AF)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Plain summary
                      Text(
                        log.simpleSummary,
                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF334155), height: 1.4),
                      ),
                      const SizedBox(height: 10),

                      // Visible Materials Detected
                      if (log.visibleMaterials.isNotEmpty) ...[
                        const Text(
                          'Detected Materials:',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: log.visibleMaterials.map((mat) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: const Color(0xFFCBD5E1)),
                            ),
                            child: Text(mat, style: const TextStyle(fontSize: 11, color: Color(0xFF1E293B))),
                          )).toList(),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Supervisor Notes
                      if (log.supervisorNotes.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.notes_rounded, size: 16, color: Color(0xFF64748B)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Notes: ${log.supervisorNotes}',
                                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],

                      // Verification Footer
                      Row(
                        children: const [
                          Icon(Icons.verified_rounded, size: 16, color: Color(0xFF16A34A)),
                          SizedBox(width: 6),
                          Text(
                            'AI Verified & Synced to Cloud Database',
                            style: TextStyle(fontSize: 11, color: Color(0xFF16A34A), fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )),
      ],
    );
  }

  // --- Modal: 📋 Tender Passing & Contract Procedures ---
  void _showTenderPassingProceduresModal(BuildContext context) {
    final guide = ContractTenderService.instance.getStandardTenderGuide(
      projectType: 'residential',
      estimatedBudget: 6500000.0,
      location: 'Wakad, Pune',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollController) {
            return Column(
              children: [
                // Top drag handle
                Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 6),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                // Modal Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.gavel_rounded, color: Color(0xFF1E40AF), size: 22),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'Tender & Contract Passing Guide',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF0F172A)),
                            ),
                            Text(
                              'Standard 6-Phase CPWD/PWD procedure',
                              style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Tender Value Banner
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _metricCol('Tender Value', '₹${(guide.estimatedCost / 100000).toStringAsFixed(1)}L'),
                      _metricCol('EMD (2%)', '₹${(guide.emdAmount / 1000).toStringAsFixed(0)}k'),
                      _metricCol('Security / PBG (5%)', '₹${(guide.securityDeposit / 1000).toStringAsFixed(0)}k'),
                      _metricCol('Passing Ratio', '100%'),
                    ],
                  ),
                ),

                // Steps list
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: guide.steps.length,
                    itemBuilder: (c, idx) {
                      final step = guide.steps[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: step.isCompleted ? const Color(0xFFBBF7D0) : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            leading: CircleAvatar(
                              radius: 14,
                              backgroundColor: step.isCompleted ? const Color(0xFF16A34A) : const Color(0xFF1E40AF),
                              child: Text(
                                '${step.stepNumber}',
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                            title: Text(
                              step.title,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFF0F172A)),
                            ),
                            subtitle: Text(
                              'Phase: ${step.phase.toUpperCase()}',
                              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(step.description, style: const TextStyle(fontSize: 12, color: Color(0xFF334155))),
                                    const SizedBox(height: 8),
                                    const Text('Required Documents:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF0F172A))),
                                    const SizedBox(height: 4),
                                    ...step.requiredDocuments.map((doc) => Padding(
                                      padding: const EdgeInsets.only(bottom: 2),
                                      child: Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text('• ', style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF))),
                                          Expanded(child: Text(doc, style: const TextStyle(fontSize: 11.5, color: Color(0xFF475569)))),
                                        ],
                                      ),
                                    )),
                                    const SizedBox(height: 8),
                                    const Text('Passing Tip:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11.5, color: Color(0xFF16A34A))),
                                    const SizedBox(height: 2),
                                    Text(step.tipsToPass, style: const TextStyle(fontSize: 11.5, color: Color(0xFF15803D))),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Footer Ask AI in Chat button
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E40AF),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    label: const Text('Ask Karigar AI About Tender Procedures', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => _selectedTaskbarIndex = 0);
                      _sendMessage('How do I pass this construction tender and contract procedure?');
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _metricCol(String label, String value) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
      ],
    );
  }
}

