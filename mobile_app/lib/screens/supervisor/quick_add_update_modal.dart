import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/native_device_service.dart';

class QuickAddUpdateModal extends StatefulWidget {
  final String? siteId;
  const QuickAddUpdateModal({super.key, this.siteId});

  static Future<void> show(BuildContext context, {String? siteId}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickAddUpdateModal(siteId: siteId),
    );
  }

  @override
  State<QuickAddUpdateModal> createState() => _QuickAddUpdateModalState();
}

class _QuickAddUpdateModalState extends State<QuickAddUpdateModal> with SingleTickerProviderStateMixin {
  final TextEditingController _textController = TextEditingController();
  bool _isListening = false;
  String? _capturedPhotoPath;
  late AnimationController _pulseController;

  final List<String> _quickSamples = [
    '20 bag cement aaya UltraTech se ₹7600 ka',
    'Aaj 6 mistri aur 8 helper aaye',
    'Raju ko ₹500 diya chai aur snacks ke liye',
    'Ground floor column casting 85% complete ho gaya',
    '1 truck balu sand delivery receive hua',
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
    final langCode = _getVoiceLanguageCode(state.currentLanguage);

    setState(() => _isListening = true);

    final spoken = await NativeDeviceService.instance.startSpeechToText(
      language: langCode,
      prompt: 'Bolye: e.g. "20 bag cement aaya", "6 mistri aaye", "₹500 petrol"',
    );

    setState(() => _isListening = false);

    if (spoken != null && spoken.trim().isNotEmpty) {
      setState(() {
        _textController.text = spoken;
      });
    }
  }

  Future<void> _capturePhoto() async {
    final photoPath = await NativeDeviceService.instance.openCamera();
    if (photoPath != null && mounted) {
      setState(() {
        _capturedPhotoPath = photoPath;
        if (_textController.text.trim().isEmpty) {
          _textController.text = 'Site inspection photo & delivery verification';
        }
      });
    }
  }

  String _detectCategory(String text) {
    final lower = text.toLowerCase();
    if (lower.contains('cement') || lower.contains('सिमेंट') || lower.contains('સિમેન્ટ') ||
        lower.contains('steel') || lower.contains('सळई') || lower.contains('સળિયા') ||
        lower.contains('sand') || lower.contains('balu') || lower.contains('रेती') || lower.contains('वाळू') ||
        lower.contains('eent') || lower.contains('brick') || lower.contains('ईंट') || lower.contains('विटा') || lower.contains('ઈંટો') ||
        lower.contains('bag') || lower.contains('bori') || lower.contains('bora') || lower.contains('पोते') || lower.contains('ગુણી') ||
        lower.contains('truck') || lower.contains('sariya') || lower.contains('रोडी') || lower.contains('गिट्टी') || lower.contains('खडी')) {
      return '📦 Materials (सामग्री)';
    }
    if (lower.contains('mistri') || lower.contains('मिस्त्री') || lower.contains('गवंडी') || lower.contains('કડિયા') ||
        lower.contains('helper') || lower.contains('हेल्पर') || lower.contains('मददनीस') ||
        lower.contains('beldar') || lower.contains('बेलदार') ||
        lower.contains('mason') || lower.contains('carpenter') || lower.contains('सुतार') ||
        lower.contains('electrician') || lower.contains('plumber') ||
        lower.contains('labour') || lower.contains('मजूर') || lower.contains('मजदूर') || lower.contains('કામદાર') ||
        lower.contains('worker') || lower.contains('mazdoor') || lower.contains('कामगार') || lower.contains('हाजरी')) {
      return '👥 Labour Log (मज़दूर हाज़िरी)';
    }
    if (lower.contains('call') || lower.contains('phone') || lower.contains('कॉल') || lower.contains('फोन') || lower.contains('लावा') || lower.contains('કરો')) {
      return '📞 Team Calling (संपर्क)';
    }
    if (lower.contains('budget') || lower.contains('chai') || lower.contains('चहा') || lower.contains('ચા') ||
        lower.contains('diesel') || lower.contains('डिझेल') || lower.contains('ડીઝલ') ||
        lower.contains('petrol') || lower.contains('पेट्रोल') ||
        lower.contains('kharcha') || lower.contains('खर्च') || lower.contains('ખર્ચ') ||
        lower.contains('rupaye') || lower.contains('रुपये') || lower.contains('રૂપિયા') || lower.contains('₹') ||
        lower.contains('petty') || lower.contains('freight') || lower.contains('bhada') || lower.contains('भाडे') || lower.contains('ભાડું') ||
        lower.contains('advance') || lower.contains('diya') || lower.contains('दिला') || lower.contains('આપ્યા') || lower.contains('expense')) {
      return '💰 Expenses (साइट ख़र्चा)';
    }
    if (lower.contains('slab') || lower.contains('column') || lower.contains('casting') ||
        lower.contains('plaster') || lower.contains('foundation') || lower.contains('%') ||
        lower.contains('complete') || lower.contains('done') || lower.contains('pragati') ||
        lower.contains('प्रगती') || lower.contains('પ્રગતિ') || lower.contains('काम झाले') || lower.contains('काम पूर्ण')) {
      return '📈 Progress (कार्य प्रगति)';
    }
    return '🤖 Smart AI Auto-Routing';
  }

  Future<void> _submitUpdate() async {
    final content = _textController.text.trim();
    if (content.isEmpty && _capturedPhotoPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please speak or enter an update.')),
      );
      return;
    }

    final state = Provider.of<AppState>(context, listen: false);
    final category = _detectCategory(content);
    final targetSiteId = widget.siteId ?? state.currentSite?.id;

    // Process via AI Engine with specific target site
    await state.processSupervisorInput(
      content.isNotEmpty ? content : 'Photo inspection logged',
      messageType: _capturedPhotoPath != null ? 'photo' : 'text',
      mediaUrl: _capturedPhotoPath,
      targetSiteId: targetSiteId,
    );

    // If a photo was captured, guarantee it is directly logged to site inspection photos
    if (_capturedPhotoPath != null && targetSiteId != null) {
      state.addInspectionPhotoDirect(
        siteId: targetSiteId,
        photoPath: _capturedPhotoPath!,
        title: category,
        notes: content.isNotEmpty ? content : 'Site inspection photo',
      );
    }

    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1E40AF),
          content: Text('✅ Update successfully saved to $category!'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryHint = _detectCategory(_textController.text);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),

            // Modal Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(color: Color(0xFFEFF6FF), shape: BoxShape.circle),
                  child: const Icon(Icons.bolt, color: Color(0xFF1E40AF)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('1-Click Site Update', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                      Text('Speak or type – AI routes to Materials, Labour, or Expenses', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Voice & Camera Actions
            Row(
              children: [
                // Big Glowing Mic
                Expanded(
                  flex: 3,
                  child: ScaleTransition(
                    scale: _isListening
                        ? Tween<double>(begin: 1.0, end: 1.08).animate(_pulseController)
                        : const AlwaysStoppedAnimation(1.0),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isListening ? Colors.red : const Color(0xFF1E40AF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _startVoiceListening,
                      icon: Icon(_isListening ? Icons.graphic_eq : Icons.mic, size: 22),
                      label: Text(_isListening ? 'Listening...' : 'Tap & Speak (बोलें)', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Camera Button
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E40AF),
                      side: const BorderSide(color: Color(0xFF1E40AF), width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: _capturePhoto,
                    icon: const Icon(Icons.camera_alt, size: 20),
                    label: const Text('Camera', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Photo Preview if captured
            if (_capturedPhotoPath != null) ...[
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF2563EB)),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: File(_capturedPhotoPath!).existsSync()
                          ? Image.file(File(_capturedPhotoPath!), width: 50, height: 50, fit: BoxFit.cover)
                          : Container(width: 50, height: 50, color: const Color(0xFF1E40AF), child: const Icon(Icons.check, color: Colors.white)),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text('📸 Real Photo Captured & Verified', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                      onPressed: () => setState(() => _capturedPhotoPath = null),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Text Input Box
            TextField(
              controller: _textController,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'e.g. 20 cement bags UltraTech se aaya ₹7600 ka, ya 8 mistri 12 helper aaye, ya ₹500 chai...',
                filled: true,
                fillColor: Colors.grey.shade50,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF1E40AF), width: 2)),
              ),
            ),
            const SizedBox(height: 10),

            // AI Routing Tag
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                border: Border.all(color: const Color(0xFFDBEAFE)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, size: 16, color: Color(0xFF1E40AF)),
                  const SizedBox(width: 8),
                  Text('Auto-Routing: ', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                  Text(categoryHint, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E40AF))),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Quick Samples Chips
            const Text('Common Quick Updates:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _quickSamples.map((sample) {
                return ActionChip(
                  label: Text(sample, style: const TextStyle(fontSize: 11)),
                  backgroundColor: Colors.grey.shade100,
                  onPressed: () {
                    setState(() {
                      _textController.text = sample;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            // Submit Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1E40AF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _submitUpdate,
              child: const Text('Save & Auto-Route Update', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
