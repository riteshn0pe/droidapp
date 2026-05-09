import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt; // 1. Import package

class GeminiInputBar extends StatefulWidget {
  final TextEditingController controller;
  final Function(bool isReasoningOn) onSend; 
  final VoidCallback onMacroTap;
  final VoidCallback onAppGuideTap;
  final List<Widget> activeChips;

  const GeminiInputBar({
    super.key,
    required this.controller,
    required this.onSend,
    required this.onMacroTap,
    required this.onAppGuideTap,
    this.activeChips = const [],
  });

  @override
  State<GeminiInputBar> createState() => _GeminiInputBarState();
}

class _GeminiInputBarState extends State<GeminiInputBar> {
  bool _isReasoningOn = false;
  
  // 2. Add Speech variables
  late stt.SpeechToText _speech;
  bool _isListening = false;
  bool _speechEnabled = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initSpeech();
  }

  // 3. Initialize Speech
  void _initSpeech() async {
    _speechEnabled = await _speech.initialize(
      onError: (val) => setState(() => _isListening = false),
      onStatus: (val) {
        if (val == 'done' || val == 'notListening') {
          setState(() => _isListening = false);
        }
      },
    );
    setState(() {});
  }

  // 4. Toggle Listening
  void _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    } else {
      if (!_speechEnabled) {
        _initSpeech(); // Try re-init if failed previously
        return;
      }
      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (val) {
          setState(() {
            // Append text or replace? Usually replacing while speaking is cleaner for short commands
            widget.controller.text = val.recognizedWords;
            // Ensure cursor stays at end
            widget.controller.selection = TextSelection.fromPosition(
                TextPosition(offset: widget.controller.text.length));
          });
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -5),
          )
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.activeChips.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(spacing: 8, children: widget.activeChips),
              ),
            ),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              InkWell(
                onTap: _showToolsMenu,
                borderRadius: BorderRadius.circular(50),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, size: 24, color: Colors.black87),
                ),
              ),
              
              const SizedBox(width: 12),

              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(28),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 16, right: 8, bottom: 2),
                          child: TextField(
                            controller: widget.controller,
                            minLines: 1,
                            maxLines: 6,
                            style: const TextStyle(fontSize: 16),
                            decoration: InputDecoration(
                              // 5. Dynamic hint text based on state
                              hintText: _isListening ? "Listening..." : "Enter task...",
                              hintStyle: TextStyle(
                                color: _isListening ? Colors.deepPurple : Colors.black45
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ),

                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _isReasoningOn = !_isReasoningOn),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              margin: const EdgeInsets.only(right: 4, bottom: 4),
                              decoration: BoxDecoration(
                                color: _isReasoningOn ? Colors.deepPurple[50] : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: _isReasoningOn ? Colors.deepPurple : Colors.transparent,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.psychology, 
                                    size: 20,
                                    color: _isReasoningOn ? Colors.deepPurple : Colors.grey[600],
                                  ),
                                  if (_isReasoningOn) ...[
                                    const SizedBox(width: 4),
                                    const Text("Smart", style: TextStyle(fontSize: 12, color: Colors.deepPurple, fontWeight: FontWeight.bold)),
                                  ]
                                ],
                              ),
                            ),
                          ),

                          // 6. NEW MIC ICON
                          GestureDetector(
                            onTap: _toggleListening,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 4, right: 8), // Adjusted margin
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _isListening ? Colors.redAccent : Colors.transparent, // Visual feedback
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isListening ? Icons.mic_off : Icons.mic, 
                                size: 20, 
                                color: _isListening ? Colors.white : Colors.black54
                              ),
                            ),
                          ),

                          GestureDetector(
                            onTap: () => widget.onSend(_isReasoningOn),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 4, right: 4),
                              padding: const EdgeInsets.all(8),
                              decoration: const BoxDecoration(
                                color: Colors.black,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.arrow_upward, size: 20, color: Colors.white),
                            ),
                          ),
                        ],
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

  void _showToolsMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildMenuItem(
              icon: Icons.flash_on, 
              color: Colors.orange, 
              title: "Macros", 
              desc: "Saved prompts", 
              onTap: widget.onMacroTap
            ),
            const Divider(height: 24, indent: 60),
            _buildMenuItem(
              icon: Icons.map, 
              color: Colors.blue, 
              title: "App Guide", 
              desc: "Navigation hints", 
              onTap: widget.onAppGuideTap
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({required IconData icon, required Color color, required String title, required String desc, required VoidCallback onTap}) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
        child: Icon(icon, color: color),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text(desc),
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
    );
  }
}





