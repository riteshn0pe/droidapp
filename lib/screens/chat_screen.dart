import 'package:droidapp/widgets/history_dropdown.dart';
import 'package:droidapp/widgets/input_widget.dart';
import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../logic/task_bloc.dart';
import '../logic/connection_bloc.dart';
import '../logic/macro_bloc.dart';
import 'setup_screen.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  
  // State: Single Macro (Text Template)
  String? _selectedMacroName;
  
  // State: Multiple App Guides (Context)
  final List<Map<String, String>> _selectedAppGuides = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("DroidRun Agent"),
        actions: [
          IconButton(
            icon: const Icon(Icons.keyboard, color: Colors.blueGrey),
            tooltip: "Fix Keyboard",
            onPressed: () async {
              try {
                await context.read<ConnectionBloc>().api.fixKeyboard();
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Resetting Keyboard...")));
              } catch (e) { /* ignore */ }
            },
          ),
          IconButton(
            icon: const Icon(Icons.info_outline, color: Colors.black54),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SetupScreen())),
          ),
          BlocBuilder<ConnectionBloc, ConnectionState>(
            builder: (context, state) {
              return Container(
                margin: const EdgeInsets.only(right: 16, left: 8),
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: state is ConnectionSuccess ? Colors.green : Colors.red,
                  shape: BoxShape.circle,
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.stop_circle_outlined, color: Colors.red),
            onPressed: () => context.read<TaskBloc>().add(StopTask()),
          )
        ],
      ),
      body: Column(

        
        children: [

          // [NEW] Insert History Dropdown Here
          HistoryDropdown(
            api: context.read<ConnectionBloc>().api, // Access API from Bloc
            onHistorySelect: (text) {
              setState(() {
                _controller.text = text; // Populate input
              });
            },
          ),

          
          Expanded(
            child: BlocConsumer<TaskBloc, TaskState>(
              listener: (context, state) {
                if (state is TaskSuccess) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.result), backgroundColor: Colors.green));
                }
              },
              builder: (context, state) {
                if (state is TaskInitializing) return const Center(child: CircularProgressIndicator());
                if (state is TaskRunning) return _buildLogView(state);
                if (state is TaskSuccess) return _buildSuccessView(state.result);
                if (state is TaskFailure) return _buildErrorView(state.error);
                return const Center(child: Text("Agent is Ready.", textAlign: TextAlign.center));
              },
            ),
          ),
          
          // --- INPUT BAR ---
          GeminiInputBar(
            controller: _controller,
            onMacroTap: () => _showMacroSheet(context),
            onAppGuideTap: () => _showAppGuideSheet(context),
            onSend: (bool isReasoningEnabled) => _handleSend(isReasoningEnabled),
            activeChips: [
              // 1. Macro Chip
              if (_selectedMacroName != null)
                InputChip(
                  label: Text("Macro: $_selectedMacroName", style: const TextStyle(fontSize: 12)),
                  avatar: const Icon(Icons.flash_on, size: 16, color: Colors.orange),
                  backgroundColor: Colors.orange.withOpacity(0.1),
                  deleteIconColor: Colors.grey,
                  onDeleted: () {
                    setState(() {
                      _selectedMacroName = null;
                      _controller.clear(); 
                    });
                  },
                ),
              
              // 2. App Guide Chips
              ..._selectedAppGuides.map((guide) {
                return InputChip(
                  label: Text(guide['name']!, style: const TextStyle(fontSize: 12)),
                  avatar: const Icon(Icons.map, size: 16, color: Colors.blue),
                  backgroundColor: Colors.blue.withOpacity(0.1),
                  deleteIconColor: Colors.grey,
                  onDeleted: () {
                    setState(() {
                      _selectedAppGuides.remove(guide);
                    });
                  },
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

void _handleSend(bool isReasoningEnabled) {
    if (_controller.text.isNotEmpty) {
      StringBuffer finalAppCardBuffer = StringBuffer();
      
      // Combine guides... (Keep existing logic)
      for (var guide in _selectedAppGuides) {
        finalAppCardBuffer.writeln("\n--- APP GUIDE: ${guide['name']} ---");
        finalAppCardBuffer.writeln(guide['content']);
      }

      String? finalAppCard = finalAppCardBuffer.isNotEmpty ? finalAppCardBuffer.toString() : null;
      
      // Pass reasoning flag to Bloc
      context.read<TaskBloc>().add(SubmitTask(
        _controller.text, 
        appCard: finalAppCard,
        reasoning: isReasoningEnabled // [NEW]
      ));
      
      _controller.clear();
      setState(() {
        _selectedMacroName = null;
        _selectedAppGuides.clear();
      });
      FocusScope.of(context).unfocus();
    }
  }

  // --- SHEET HELPERS ---

  void _showMacroSheet(BuildContext context) {
    context.read<MacroBloc>().add(FetchData()); 
    _showGenericSheet(
      context: context,
      title: "Saved Macros",
      icon: Icons.flash_on,
      color: Colors.orangeAccent,
      onCreate: () => _showCreateMacroDialog(context),
      itemBuilder: (state) {
        if (state.macros.isEmpty) return const Center(child: Text("No Macros found."));
        return ListView.builder(
          itemCount: state.macros.length,
          itemBuilder: (ctx, i) {
            final m = state.macros[i];
            return ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.orangeAccent, child: Icon(Icons.flash_on, color: Colors.white)),
              title: Text(m['name']),
              subtitle: Text(m['template'], maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedMacroName = m['name'];
                  _controller.text = m['template'];
                });
                if (m['template'].contains("{{")) {
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill in variables")));
                }
              },
            );
          },
        );
      }
    );
  }

  void _showAppGuideSheet(BuildContext context) {
    context.read<MacroBloc>().add(FetchData());
    _showGenericSheet(
      context: context,
      title: "App Guides",
      icon: Icons.map,
      color: Colors.blueAccent,
      onCreate: () => _showCreateAppGuideDialog(context),
      itemBuilder: (state) {
        if (state.appGuides.isEmpty) return const Center(child: Text("No Guides found."));
        return ListView.builder(
          itemCount: state.appGuides.length,
          itemBuilder: (ctx, i) {
            final g = state.appGuides[i];
            return ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.map, color: Colors.white)),
              title: Text(g['title']),
              subtitle: Text(g['app_name'], style: TextStyle(color: Colors.grey[600])),
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  // Add to list (supports multiple)
                  _selectedAppGuides.add({"name": g['title'], "content": g['content']});
                });
              },
            );
          },
        );
      }
    );
  }

  void _showGenericSheet({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onCreate,
    required Widget Function(MacroLoaded state) itemBuilder,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(width: 40, height: 4, color: Colors.grey[300]),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                TextButton.icon(icon: const Icon(Icons.add), label: const Text("Create"), onPressed: () { Navigator.pop(ctx); onCreate(); })
              ],
            ),
            const Divider(),
            Expanded(
              child: BlocBuilder<MacroBloc, MacroState>(
                builder: (context, state) {
                  if (state is MacroLoading) return const Center(child: CircularProgressIndicator());
                  if (state is MacroLoaded) return itemBuilder(state);
                  return const Text("Error loading data.");
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  // --- DIALOGS ---

  // [CORRECTED] Macro Dialog - Removed App Card Field
  void _showCreateMacroDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final templateCtrl = TextEditingController(text: _controller.text);

    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text("New Macro"),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Macro Name")),
        const SizedBox(height: 10),
        TextField(controller: templateCtrl, decoration: const InputDecoration(labelText: "Instruction Template"), maxLines: 3),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
        ElevatedButton(onPressed: () {
          if (nameCtrl.text.isNotEmpty) {
            // [CORRECTED] Calling CreateMacro with only 2 args
            context.read<MacroBloc>().add(CreateMacro(nameCtrl.text, templateCtrl.text));
            Navigator.pop(ctx);
          }
        }, child: const Text("Save"))
      ],
    ));
  }

  // [NEW] App Guide Dialog
  void _showCreateAppGuideDialog(BuildContext context) {
    final appNameCtrl = TextEditingController(); 
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();

    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text("New App Guide"),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: appNameCtrl, decoration: const InputDecoration(labelText: "Target App (e.g. YouTube)")),
          const SizedBox(height: 10),
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: "Guide Title (e.g. Search)")),
          const SizedBox(height: 10),
          TextField(controller: contentCtrl, decoration: const InputDecoration(labelText: "Navigation Hints / Steps"), maxLines: 4),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
        ElevatedButton(onPressed: () {
          if (titleCtrl.text.isNotEmpty) {
            context.read<MacroBloc>().add(CreateAppGuide(appNameCtrl.text, titleCtrl.text, contentCtrl.text));
            Navigator.pop(ctx);
          }
        }, child: const Text("Save"))
      ],
    ));
  }

  // View Widgets
  Widget _buildLogView(TaskRunning state) => ListView.builder(itemCount: state.logs.length, itemBuilder: (c, i) => Text(state.logs[i], style: const TextStyle(fontSize: 10)));
  Widget _buildSuccessView(String msg) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.check, color: Colors.green), Text(msg)]));
  Widget _buildErrorView(String msg) => Center(child: Text(msg, style: const TextStyle(color: Colors.red)));
}

