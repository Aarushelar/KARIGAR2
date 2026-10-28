import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../../services/native_device_service.dart';
import '../../services/ai_cost_and_resource_service.dart';
import '../../services/excel_export_service.dart';
import '../../services/pdf_report_service.dart';
import '../supervisor/site_workspace_screen.dart';
import '../contractor/site_detail_screen.dart';

class VoiceAiAssistantScreen extends StatefulWidget {
  const VoiceAiAssistantScreen({super.key});

  @override
  State<VoiceAiAssistantScreen> createState() => _VoiceAiAssistantScreenState();
}

class _VoiceAiAssistantScreenState extends State<VoiceAiAssistantScreen> with SingleTickerProviderStateMixin {
  final TextEditingController _queryController = TextEditingController();
  bool _isListening = false;
  bool _isProcessing = false;
  AiAnalysisResult? _currentAnalysis;
  Map<String, dynamic>? _lastLoggedAction;
  Map<String, dynamic>? _executiveReport;
  late AnimationController _pulseController;

  final List<String> _contractorSuggestions = [
    'Site 1 (Green Villa) ka progress aur kaam batao',
    'Call Supervisor Ramesh (+91 98123 45678)',
    'Labour kitne hain aur total kharcha kitna hua?',
    'Download Full Excel Sheet for materials and labour',
    'सर्व साइट्सचा अंतिम प्रगती अहवाल द्या (Marathi)',
    'બધી સાઇટનો પ્રગતિ રિપોર્ટ આપો (Gujarati)',
    'Which site has delays or safety alerts?',
  ];

  final List<String> _supervisorSuggestions = [
    'Aaj 6 mistri aur 8 helper aaye',
    'Call Contractor Vikram (+91 98765 43210)',
    '20 pack cement received UltraTech se ₹7600',
    '2000 diesel bhara generator ke liye',
    'Raju ko ₹800 diya chai aur snacks ke liye',
    'आज 6 मिस्त्री आणि 4 मजूर आले (Marathi)',
    'આજે ૪ કડિયા અને ૬ મજૂર આવ્યા (Gujarati)',
    'Ground floor column casting 85% complete',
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
    _queryController.dispose();
    _pulseController.dispose();
    super.dispose();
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

  Future<void> _startVoiceListening() async {
    final state = Provider.of<AppState>(context, listen: false);
    final isContractor = state.currentUser?.role == UserRole.contractor;

    setState(() => _isListening = true);

    final langCode = _getVoiceLanguageCode(state.currentLanguage);
    final prompt = isContractor
        ? (state.currentLanguage == 'mr'
            ? 'बोला: "साईट 1 ची प्रगती सांगा", "सुपरवायझरला कॉल करा", "एक्सेल शीट तयार करा"...'
            : (state.currentLanguage == 'gu'
                ? 'બોલો: "સાઇટ 1 ની પ્રગતિ જણાવો", "સુપરવાઇઝરને કોલ કરો", "એક્સેલ બનાવો"...'
                : 'Bolye: "Site 1 ka progress aur kaam batao", "Call supervisor", "Full report do"...'))
        : (state.currentLanguage == 'mr'
            ? 'बोला: "६ गवंडी आणि ४ मजूर आले", "२००० डिझेल भरले", "ठेकेदाराला कॉल करा"...'
            : (state.currentLanguage == 'gu'
                ? 'બોલો: "૪ કડિયા ૬ મજૂર આવ્યા", "૫૦૦ ડીઝલ", "કોન્ટ્રાક્ટરને ફોન કરો"...'
                : 'Bolye: "6 mistri aur 8 helper aaye", "2000 diesel bhara", "Call contractor"...'));

    final spokenText = await NativeDeviceService.instance.startSpeechToText(
      language: langCode,
      prompt: prompt,
    );

    setState(() => _isListening = false);

    if (spokenText != null && spokenText.trim().isNotEmpty) {
      _queryController.text = spokenText;
      await _handleCommand(spokenText);
    }
  }

  Future<void> _handleCommand(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return;

    setState(() {
      _isProcessing = true;
      _lastLoggedAction = null;
      _currentAnalysis = null;
      _executiveReport = null;
    });

    final state = Provider.of<AppState>(context, listen: false);
    final isContractor = state.currentUser?.role == UserRole.contractor;

    if (isContractor) {
      await _handleContractorQuery(cleanQuery, state);
    } else {
      await _handleSupervisorQuery(cleanQuery, state);
    }

    setState(() => _isProcessing = false);
  }

  Future<void> _handleContractorQuery(String query, AppState state) async {
    final lower = query.toLowerCase();

    // 1. Team Calling for Contractor ("Call supervisor", "Call Ramesh", "सुपरवायझरला कॉल करा", "Call client")
    final isCall = lower.contains('call') || lower.contains('phone') || lower.contains('dial') ||
        lower.contains('कॉल') || lower.contains('फोन') || lower.contains('lava') || lower.contains('लावा') || lower.contains('કરો');
    if (isCall) {
      String contactName = 'Supervisor Ramesh Kumar';
      String contactPhone = '+919812345678';
      if (lower.contains('client') || lower.contains('malik') || lower.contains('owner') || lower.contains('sharma') || lower.contains('मालिक') || lower.contains('ક્લાયન્ટ')) {
        contactName = 'Client Mr. Sharma';
        contactPhone = '+919811122233';
      } else if (lower.contains('contractor') || lower.contains('partner') || lower.contains('vikram')) {
        contactName = 'Contractor Vikram';
        contactPhone = '+919876543210';
      }

      await NativeDeviceService.instance.makePhoneCall(contactPhone);
      _executiveReport = {
        'type': 'call_connected',
        'message': '📞 Direct Calling Connected: $contactName ($contactPhone)',
        'contactName': contactName,
        'contactPhone': contactPhone,
      };
      return;
    }

    // 2. Check if contractor wants Excel export
    if (lower.contains('excel') || lower.contains('sheet') || lower.contains('download excel') || lower.contains('csv') || lower.contains('एक्सेल') || lower.contains('રિપોર્ટ શીટ')) {
      final targetSite = state.currentSite ?? (state.sites.isNotEmpty ? state.sites.first : null);
      if (targetSite != null) {
        final siteMat = state.materials.where((m) => m.siteId == targetSite.id).toList();
        final siteLab = state.labour.where((l) => l.siteId == targetSite.id).toList();
        final siteExp = state.expenses.where((e) => e.siteId == targetSite.id).toList();
        final siteStg = state.siteStages.where((s) => s.siteId == targetSite.id).toList();

        await ExcelExportService.instance.exportAndShareFullSiteExcel(
          site: targetSite,
          materials: siteMat,
          labours: siteLab,
          expenses: siteExp,
          stages: siteStg,
        );

        _executiveReport = {
          'type': 'excel_exported',
          'site': targetSite,
          'message': 'Excel spreadsheet (.csv / xlsx) generated and shared for ${targetSite.name}!',
        };
        return;
      }
    }

    // 3. Determine target site (e.g. Site 1 / Green Villa, Site 2 / Skyline, or first active site)
    SiteModel? targetSite = state.currentSite;
    if (lower.contains('site 2') || lower.contains('skyline') || lower.contains('heights') || lower.contains('साईट २') || lower.contains('સાઇટ ૨')) {
      if (state.sites.length > 1) {
        targetSite = state.sites[1];
      }
    } else if (lower.contains('site 1') || lower.contains('green villa') || lower.contains('villa') || lower.contains('साईट १') || lower.contains('સાઇટ १') || targetSite == null) {
      if (state.sites.isNotEmpty) {
        targetSite = state.sites.first;
      }
    }

    final finalSite = targetSite;
    if (finalSite != null) {
      // If contractor is giving an action command (e.g. "add 20 bag cement" or "approve payment")
      final isAction = lower.contains('cement') || lower.contains('steel') || lower.contains('sand') ||
          lower.contains('payment') || lower.contains('approve') || lower.contains('order') || lower.contains('labour');
      if (isAction) {
        await state.processSupervisorInput(query, messageType: 'audio', targetSiteId: finalSite.id);
        await state.loadSites();
        await state.loadSiteData();
      }

      final siteMat = state.materials.where((m) => m.siteId == finalSite.id).toList();
      final siteLab = state.labour.where((l) => l.siteId == finalSite.id).toList();
      final siteExp = state.expenses.where((e) => e.siteId == finalSite.id).toList();
      final siteStg = state.siteStages.where((s) => s.siteId == finalSite.id).toList();
      final siteAlerts = state.alerts.where((a) => a.siteId == finalSite.id && !a.isRead).toList();
      final siteDelays = state.delays.where((d) => d.siteId == finalSite.id && d.status == 'open').toList();

      final totalMat = siteMat.fold(0.0, (s, m) => s + m.cost);
      final totalLab = siteLab.fold(0.0, (s, l) => s + (l.count * l.wageRate));
      final totalExp = siteExp.fold(0.0, (s, e) => s + e.amount);
      final grandTotal = totalMat + totalLab + totalExp;
      final totalWorkers = siteLab.fold(0, (s, l) => s + l.count);

      final completedStages = siteStg.where((s) => s.isCompleted).toList();
      final pendingStages = siteStg.where((s) => !s.isCompleted).toList();

      _executiveReport = {
        'type': 'executive_summary',
        'site': finalSite,
        'materials': siteMat,
        'labour': siteLab,
        'expenses': siteExp,
        'stages': siteStg,
        'totalMat': totalMat,
        'totalLab': totalLab,
        'totalExp': totalExp,
        'grandTotal': grandTotal,
        'totalWorkers': totalWorkers,
        'completedStages': completedStages,
        'pendingStages': pendingStages,
        'alertsCount': siteAlerts.length,
        'delaysCount': siteDelays.length,
        'query': query,
      };
    } else {
      // Fallback to civil analysis if no site
      _currentAnalysis = AiCostAndResourceService.instance.analyzeVoiceCommand(
        query: query,
        currentSite: null,
        siteExpenses: state.expenses,
        siteLabour: state.labour,
        siteMaterials: state.materials,
      );
    }
  }

  Future<void> _handleSupervisorQuery(String query, AppState state) async {
    final site = state.currentSite ?? (state.sites.isNotEmpty ? state.sites.first : null);
    final lower = query.toLowerCase();

    // Check Calling Command ("Call contractor", "Contractor ko phone lagao", "Call Vikram", "ठेकेदाराला कॉल करा")
    final isCall = lower.contains('call') || lower.contains('phone') || lower.contains('dial') ||
        lower.contains('कॉल') || lower.contains('फोन') || lower.contains('lava') || lower.contains('लावा') || lower.contains('કરો') || lower.contains('ring');

    if (isCall) {
      String contactName = 'Contractor Vikram';
      String contactPhone = '+919876543210';
      if (lower.contains('supervis') || lower.contains('ramesh') || lower.contains('सुपरवायझर') || lower.contains('रमेश') || lower.contains('સુપરવાઇઝર')) {
        contactName = 'Supervisor Ramesh';
        contactPhone = '+919812345678';
      } else if (lower.contains('client') || lower.contains('malik') || lower.contains('owner') || lower.contains('sharma') || lower.contains('मालिक') || lower.contains('ક્લાયન્ટ')) {
        contactName = 'Client Mr. Sharma';
        contactPhone = '+919811122233';
      }

      await NativeDeviceService.instance.makePhoneCall(contactPhone);

      _lastLoggedAction = {
        'category': 'Team Calling (ऑटो कॉल)',
        'icon': Icons.phone_in_talk,
        'query': query,
        'site': 'Dialing $contactName ($contactPhone)',
        'time': 'Just now',
      };

      if (site != null) {
        await state.processSupervisorInput(query, messageType: 'audio', targetSiteId: site.id);
      }
      return;
    }

    if (site != null) {
      final prevLabourCount = state.labour.length;
      final prevExpensesCount = state.expenses.length;
      final prevMaterialsCount = state.materials.length;

      await state.processSupervisorInput(query, messageType: 'audio', targetSiteId: site.id);
      await state.loadSites();
      await state.loadSiteData();

      String category = 'Site Update (अपडेट)';
      IconData icon = Icons.check_circle;

      if (state.labour.length > prevLabourCount || lower.contains('mistri') || lower.contains('helper') || lower.contains('labour') || lower.contains('worker') || lower.contains('मजूर') || lower.contains('गवंडी') || lower.contains('मजदूर') || lower.contains('કડિયા')) {
        category = 'Labour Attendance (मज़दूर हाज़िरी)';
        icon = Icons.people;
      } else if (state.expenses.length > prevExpensesCount || lower.contains('diesel') || lower.contains('fuel') || lower.contains('petrol') || lower.contains('chai') || lower.contains('kharcha') || lower.contains('diya') || lower.contains('खर्च') || lower.contains('डिझेल') || lower.contains('ભાડું')) {
        category = 'Site Expenses (साइट ख़र्चा)';
        icon = Icons.receipt_long;
      } else if (state.materials.length > prevMaterialsCount || lower.contains('cement') || lower.contains('steel') || lower.contains('sand') || lower.contains('brick') || lower.contains('bag') || lower.contains('pack') || lower.contains('सिमेंट') || lower.contains('रेती')) {
        category = 'Materials (सामग्री)';
        icon = Icons.inventory_2;
      } else if (lower.contains('slab') || lower.contains('column') || lower.contains('casting') || lower.contains('complete') || lower.contains('%') || lower.contains('प्रगती')) {
        category = 'Work Progress (कार्य प्रगति)';
        icon = Icons.trending_up;
      }

      _lastLoggedAction = {
        'category': category,
        'icon': icon,
        'query': query,
        'site': site.name,
        'time': 'Just now',
      };
    }

    _currentAnalysis = AiCostAndResourceService.instance.analyzeVoiceCommand(
      query: query,
      currentSite: site,
      siteExpenses: state.expenses,
      siteLabour: state.labour,
      siteMaterials: state.materials,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final isContractor = state.currentUser?.role == UserRole.contractor;
    final currentSite = state.currentSite;
    final suggestions = isContractor ? _contractorSuggestions : _supervisorSuggestions;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
        elevation: 1,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isContractor ? 'Contractor Executive AI' : 'AI Voice Assistant', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(
              currentSite != null ? 'Active Site: ${currentSite.name}' : 'Construction Intelligence',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.translate_rounded, color: Colors.white),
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
        ],
      ),
      body: Column(
        children: [
          // Blue Header Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: const Color(0xFFEFF6FF),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E40AF).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(isContractor ? Icons.insights_rounded : Icons.psychology, color: const Color(0xFF1E40AF), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isContractor
                            ? 'Contractor Executive Mode: Ask about site progress, work done, or export Excel.'
                            : 'Supervisor Logging Mode: Speak any material, labour, or expense update.',
                        style: const TextStyle(fontSize: 12, color: Color(0xFF1E40AF), fontWeight: FontWeight.bold),
                      ),
                      Text(
                        isContractor
                            ? 'Provides comprehensive status reports with 1-tap Excel/PDF exports.'
                            : 'Updates save directly to site database and reflect in Contractor Dashboard.',
                        style: const TextStyle(fontSize: 11, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Main Scrollable Area
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Quick Suggestion Chips
                Text(
                  isContractor ? 'Suggested Executive Queries:' : 'Suggested Voice Commands:',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.blueGrey),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: suggestions.map((s) {
                    return ActionChip(
                      backgroundColor: Colors.white,
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: Colors.blue.shade100),
                      ),
                      avatar: Icon(isContractor ? Icons.query_builder_rounded : Icons.mic, size: 16, color: const Color(0xFF1E40AF)),
                      label: Text(s, style: const TextStyle(fontSize: 12, color: Color(0xFF1E293B))),
                      onPressed: () {
                        _queryController.text = s;
                        _handleCommand(s);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Processing Indicator
                if (_isProcessing) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: Color(0xFF1E40AF)),
                          SizedBox(height: 12),
                          Text('AI is processing request and syncing site data...', style: TextStyle(color: Color(0xFF1E40AF), fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ],

                // 1. CONTRACTOR EXECUTIVE REPORT CARD
                if (_executiveReport != null) ...[
                  _buildExecutiveReportCard(context, state, _executiveReport!),
                  const SizedBox(height: 16),
                ],

                // 2. REAL-TIME ACTION EXECUTION CARD (Supervisor)
                if (_lastLoggedAction != null) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF2563EB), width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1E40AF).withOpacity(0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Color(0xFFEFF6FF),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(_lastLoggedAction!['icon'] as IconData, color: const Color(0xFF1E40AF), size: 22),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.check_circle, color: Color(0xFF10B981), size: 16),
                                      SizedBox(width: 4),
                                      Text(
                                        'Saved Directly to Site Section!',
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF10B981)),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Category: ${_lastLoggedAction!['category']}',
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E40AF)),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Recorded: "${_lastLoggedAction!['query']}"',
                            style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: Colors.black87),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Row(
                          children: [
                            Icon(Icons.cloud_done, size: 16, color: Color(0xFF2563EB)),
                            SizedBox(width: 6),
                            Text(
                              'Stored in SQLite & synced with Contractor Dashboard!',
                              style: TextStyle(fontSize: 11, color: Colors.black54),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (currentSite != null) ...[
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E40AF),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              minimumSize: const Size(double.infinity, 40),
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => SiteWorkspaceScreen(site: currentSite)),
                              );
                            },
                            icon: const Icon(Icons.visibility, size: 18),
                            label: const Text('View in Site Workspace Section'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 3. AI ANALYSIS & ESTIMATION CARD
                if (_currentAnalysis != null) ...[
                  _buildAnalysisCard(context, state),
                  const SizedBox(height: 16),
                ],

                if (_executiveReport == null && _lastLoggedAction == null && _currentAnalysis == null && !_isProcessing) ...[
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Column(
                        children: [
                          Icon(Icons.mic_none, size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text(
                            isContractor ? 'Tap the mic below to ask executive progress questions' : 'Tap the mic below or select a command above',
                            style: const TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isContractor
                                ? 'e.g. "Site 1 ka progress aur report batao"'
                                : 'e.g. "20 pack cement aaya" or "6 mistri aaye"',
                            style: const TextStyle(color: Colors.blueGrey, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Bottom Voice Input Bar
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, -2)),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _queryController,
                    decoration: InputDecoration(
                      hintText: isContractor ? 'Ask site progress or request report...' : 'Type or speak site update...',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: const BorderSide(color: Color(0xFF1E40AF), width: 1.5)),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                    ),
                    onSubmitted: _handleCommand,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFF1E40AF)),
                  onPressed: () => _handleCommand(_queryController.text),
                ),
                const SizedBox(width: 4),
                ScaleTransition(
                  scale: _isListening
                      ? Tween<double>(begin: 1.0, end: 1.25).animate(_pulseController)
                      : const AlwaysStoppedAnimation(1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _isListening ? Colors.red : const Color(0xFF1E40AF),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (_isListening ? Colors.red : const Color(0xFF1E40AF)).withOpacity(0.4),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: IconButton(
                      icon: Icon(_isListening ? Icons.graphic_eq : Icons.mic, color: Colors.white),
                      onPressed: _startVoiceListening,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutiveReportCard(BuildContext context, AppState state, Map<String, dynamic> report) {
    if (report['type'] == 'call_connected') {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF1D4ED8), width: 1.5),
          boxShadow: [
            BoxShadow(color: const Color(0xFF1D4ED8).withOpacity(0.12), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.phone_in_talk, color: Color(0xFF1D4ED8), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(report['contactName'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(report['contactPhone'] as String, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(report['message'] as String, style: const TextStyle(fontSize: 13, color: Color(0xFF15803D), fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1D4ED8),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 42),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => NativeDeviceService.instance.makePhoneCall(report['contactPhone'] as String),
              icon: const Icon(Icons.call, size: 18),
              label: Text('Redial ${report['contactName']}', style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    if (report['type'] == 'excel_exported') {
      final SiteModel site = report['site'] as SiteModel;
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF15803D), width: 1.5),
          boxShadow: [
            BoxShadow(color: const Color(0xFF15803D).withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Color(0xFF15803D), size: 24),
                SizedBox(width: 8),
                Text('Excel Master Spreadsheet Ready!', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
              ],
            ),
            const SizedBox(height: 8),
            Text(report['message'] as String, style: const TextStyle(fontSize: 13, color: Colors.black87)),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF15803D),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 42),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () {
                final siteMat = state.materials.where((m) => m.siteId == site.id).toList();
                final siteLab = state.labour.where((l) => l.siteId == site.id).toList();
                final siteExp = state.expenses.where((e) => e.siteId == site.id).toList();
                final siteStg = state.siteStages.where((s) => s.siteId == site.id).toList();
                ExcelExportService.instance.exportAndShareFullSiteExcel(
                  site: site,
                  materials: siteMat,
                  labours: siteLab,
                  expenses: siteExp,
                  stages: siteStg,
                );
              },
              icon: const Icon(Icons.share, size: 18),
              label: const Text('Export & Share Again (.csv / xlsx)', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    }

    final SiteModel site = report['site'] as SiteModel;
    final double totalMat = report['totalMat'] as double;
    final double totalLab = report['totalLab'] as double;
    final double grandTotal = report['grandTotal'] as double;
    final int totalWorkers = report['totalWorkers'] as int;
    final List<SiteStageModel> completed = (report['completedStages'] as List).cast<SiteStageModel>();
    final List<SiteStageModel> pending = (report['pendingStages'] as List).cast<SiteStageModel>();
    final List<MaterialModel> materials = report['materials'] as List<MaterialModel>;
    final List<LabourAttendanceModel> labour = report['labour'] as List<LabourAttendanceModel>;
    final List<ExpenseModel> expenses = report['expenses'] as List<ExpenseModel>;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF1D4ED8), width: 1.5),
        boxShadow: [
          BoxShadow(color: const Color(0xFF1D4ED8).withOpacity(0.12), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.assessment_rounded, color: Color(0xFF1D4ED8), size: 20),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'EXECUTIVE STATUS: ${site.name}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8)),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${site.progressPercentage}% COMPLETE', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Progress Gauge
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (site.progressPercentage / 100.0).clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: Colors.grey.shade200,
              color: const Color(0xFF1D4ED8),
            ),
          ),
          const SizedBox(height: 14),

          // Cost & Attendance Row
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Site Spend', style: TextStyle(fontSize: 10, color: Color(0xFF1E40AF), fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('₹${grandTotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1D4ED8))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Labour Attendance', style: TextStyle(fontSize: 10, color: Color(0xFF15803D), fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text('$totalWorkers Workers', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF15803D))),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Breakdown text
          Text(
            'Material Spend: ₹${totalMat.toStringAsFixed(0)} • Labour Wages: ₹${totalLab.toStringAsFixed(0)}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569), fontWeight: FontWeight.w600),
          ),
          const Divider(height: 20),

          // Completed Activities
          const Text('Work Completed / In Progress:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
          const SizedBox(height: 6),
          if (completed.isNotEmpty)
            ...completed.map((c) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, size: 14, color: Color(0xFF15803D)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text('${c.stageName} (100% Done)', style: const TextStyle(fontSize: 12, color: Colors.black87)),
                      ),
                    ],
                  ),
                )),
          if (pending.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  const Icon(Icons.schedule, size: 14, color: Color(0xFFD97706)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text('Current: ${pending.first.stageName} (${pending.first.completionPercent}%)', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFFD97706))),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),

          // Action Buttons: Excel Export & PDF & Site Detail
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF15803D),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    ExcelExportService.instance.exportAndShareFullSiteExcel(
                      site: site,
                      materials: materials,
                      labours: labour,
                      expenses: expenses,
                      stages: (report['stages'] as List).cast<SiteStageModel>(),
                    );
                  },
                  icon: const Icon(Icons.table_chart_rounded, size: 16),
                  label: const Text('Export Excel', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    PdfReportService.instance.previewOrSharePdf(
                      site: site,
                      period: 'Overall',
                      labours: labour,
                      materials: materials,
                      expenses: expenses,
                      progressUpdates: state.progress.where((p) => p.siteId == site.id).toList(),
                    );
                  },
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                  label: const Text('PDF Report', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF1D4ED8)),
              foregroundColor: const Color(0xFF1D4ED8),
              minimumSize: const Size(double.infinity, 38),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              state.selectSite(site);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SiteDetailScreen(site: site)),
              );
            },
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Open Full Site Dashboard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisCard(BuildContext context, AppState state) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.analytics_outlined, color: Color(0xFF1E40AF)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _currentAnalysis!.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_currentAnalysis!.summary, style: const TextStyle(fontSize: 13, color: Colors.black87)),
            const Divider(height: 24),

            // Metrics Grid
            const Text('Key Resource Metrics:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: _currentAnalysis!.metrics.entries.map((e) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(e.key, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                        Text('${e.value}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Cost Breakdown
            const Text('Itemized Cost Breakdown:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            ..._currentAnalysis!.breakdown.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
                      Expanded(child: Text(item, style: const TextStyle(fontSize: 13))),
                    ],
                  ),
                )),
            const SizedBox(height: 16),

            // Civil Recommendations
            const Text('Engineering Recommendations:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            ..._currentAnalysis!.recommendations.map((rec) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF10B981)),
                      const SizedBox(width: 6),
                      Expanded(child: Text(rec, style: const TextStyle(fontSize: 13))),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
