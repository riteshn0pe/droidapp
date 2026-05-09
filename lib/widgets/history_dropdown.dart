
import 'package:flutter/material.dart';
import '../api_service.dart';

class HistoryDropdown extends StatefulWidget {
  final ApiService api;
  final Function(String) onHistorySelect;

  const HistoryDropdown({
    super.key,
    required this.api,
    required this.onHistorySelect,
  });

  @override
  State<HistoryDropdown> createState() => _HistoryDropdownState();
}

class _HistoryDropdownState extends State<HistoryDropdown> {
  bool _isExpanded = false;
  List<String> _history = [];
  bool _isLoading = false;

  void _toggleDropdown() async {
    if (_isExpanded) {
      setState(() => _isExpanded = false);
    } else {
      setState(() {
        _isLoading = true;
        _isExpanded = true;
      });
      // Fetch fresh history every time we open it
      final data = await widget.api.getHistory();
      if (mounted) {
        setState(() {
          _history = data;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // The Toggle Header (Card Style)
        GestureDetector(
          onTap: _toggleDropdown,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2)),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, size: 20, color: Colors.purple[700]),
                    const SizedBox(width: 8),
                    const Text(
                      "Recent Tasks",
                      style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
                    ),
                  ],
                ),
                Icon(
                  _isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  color: Colors.grey,
                ),
              ],
            ),
          ),
        ),

        // The Dropdown Content (Animated)
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
          height: _isExpanded ? (_history.isEmpty ? 50 : 200.0) : 0, // Max height 200
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
            boxShadow: _isExpanded
                ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 4))]
                : [],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(12)),
            child: _isLoading
                ? const Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)))
                : _history.isEmpty
                    ? const Center(child: Text("No history yet.", style: TextStyle(color: Colors.grey)))
                    : ListView.separated(
                        padding: EdgeInsets.zero,
                        itemCount: _history.length,
                        separatorBuilder: (c, i) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = _history[index];
                          return ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                            title: Text(item, maxLines: 1, overflow: TextOverflow.ellipsis),
                            trailing: const Icon(Icons.north_west, size: 14, color: Colors.grey),
                            onTap: () {
                              widget.onHistorySelect(item);
                              setState(() => _isExpanded = false); // Close after selection
                            },
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}