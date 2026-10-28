import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/native_device_service.dart';

class QuickLogModal extends StatefulWidget {
  final String title;
  final String promptText;
  final IconData icon;
  final List<String> suggestions;

  const QuickLogModal({
    super.key,
    required this.title,
    required this.promptText,
    required this.icon,
    required this.suggestions,
  });

  static void show(
    BuildContext context, {
    required String title,
    required String promptText,
    required IconData icon,
    required List<String> suggestions,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickLogModal(
        title: title,
        promptText: promptText,
        icon: icon,
        suggestions: suggestions,
      ),
    );
  }

  @override
  State<QuickLogModal> createState() => _QuickLogModalState();
}

class _QuickLogModalState extends State<QuickLogModal> {
  final TextEditingController _controller = TextEditingController();
  bool _isListening = false;

  @override
  void dispose() {
    _controller.dispose();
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

    try {
      final spoken = await NativeDeviceService.instance.startSpeechToText(
        language: langCode,
        prompt: widget.promptText,
      );
      if (spoken != null && spoken.trim().isNotEmpty && mounted) {
        setState(() {
          _controller.text = spoken;
        });
        _submit(spoken);
      }
    } catch (e) {
      debugPrint('[QuickLogModal] Speech error: $e');
    } finally {
      if (mounted) {
        setState(() => _isListening = false);
      }
    }
  }

  void _submit(String text) {
    if (text.trim().isEmpty) return;
    final state = Provider.of<AppState>(context, listen: false);
    state.processSupervisorInput(text.trim(), messageType: 'audio');
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1E40AF),
        content: Text('✅ Voice update logged: "${text.trim()}"'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFFEFF6FF),
                child: Icon(widget.icon, color: const Color(0xFF1E40AF)),
              ),
              const SizedBox(width: 12),
              Text(
                widget.title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF)),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              )
            ],
          ),
          const SizedBox(height: 16),

          // Bot Prompt Bubble
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFDBEAFE)),
            ),
            child: Row(
              children: [
                const Icon(Icons.smart_toy_outlined, color: Color(0xFF1E40AF)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.promptText,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1E40AF)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Voice / Text Input Box
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: 'Speak or type...',
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                  ),
                  onSubmitted: _submit,
                ),
              ),
              const SizedBox(width: 8),
              // Mic Button
              GestureDetector(
                onTap: _startVoiceListening,
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: _isListening ? Colors.red : const Color(0xFF1E40AF),
                  child: Icon(
                    _isListening ? Icons.graphic_eq : Icons.mic,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Quick tap suggestions
          const Text('Tap to speak:', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.suggestions.map((s) {
              return ActionChip(
                backgroundColor: Colors.grey.shade100,
                label: Text(s, style: const TextStyle(fontSize: 13, color: Colors.black87)),
                onPressed: () {
                  _controller.text = s;
                  _submit(s);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          ElevatedButton(
            onPressed: () => _submit(_controller.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E40AF),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: const Text('Log Action', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
