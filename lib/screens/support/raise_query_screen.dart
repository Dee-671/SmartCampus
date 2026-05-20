import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/support_model.dart';
import '../../services/support_api_service.dart';
import 'dart:async';

class RaiseQueryScreen extends StatefulWidget {
  const RaiseQueryScreen({super.key});

  @override
  State<RaiseQueryScreen> createState() => _RaiseQueryScreenState();
}

class _RaiseQueryScreenState extends State<RaiseQueryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final SupportApiService _apiService = SupportApiService();

  String _category = 'Academic';
  String _priority = 'Medium';
  bool _isSubmitting = false;
  String? _suggestedCategory;

  List<FAQModel> _suggestions = [];
  Timer? _debounce;

  final List<String> _categories = ['Academic', 'Technical', 'Administrative', 'Other'];
  final List<String> _priorities = ['Low', 'Medium', 'High', 'Urgent'];

  final Map<String, List<String>> _keywordMap = {
    'Academic': ['exam', 'mark', 'result', 'assignment', 'course', 'subject', 'study', 'semester'],
    'Technical': ['bug', 'app', 'login', 'password', 'wifi', 'internet', 'error', 'crash', 'button'],
    'Administrative': ['fee', 'payment', 'hostel', 'id card', 'scholarship', 'office', 'register'],
  };

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onTitleChanged(String query) {
    _detectCategory(query);

    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.length > 2) {
        _fetchSuggestions(query);
      } else {
        setState(() => _suggestions = []);
      }
    });
  }

  void _detectCategory(String title) {
    String lowerTitle = title.toLowerCase();
    String? detected;

    _keywordMap.forEach((cat, keywords) {
      if (detected != null) return;
      for (var kw in keywords) {
        if (lowerTitle.contains(kw)) {
          detected = cat;
          break;
        }
      }
    });

    if (detected != null && detected != _category) {
      setState(() {
        _suggestedCategory = detected;
        _category = detected!; // Auto-select
      });
    } else if (detected == null && _suggestedCategory != null) {
      setState(() => _suggestedCategory = null);
    }
  }

  Future<void> _fetchSuggestions(String query) async {
    try {
      final faqs = await _apiService.fetchFAQs(search: query);
      setState(() => _suggestions = faqs.take(3).toList());
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('studentId');
      if (userId == null) throw Exception('User not logged in');

      final success = await _apiService.createQuery(
        userId: int.parse(userId),
        title: _titleController.text,
        description: _descController.text,
        category: _category,
        priority: _priority,
      );

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Query raised successfully!')));
          Navigator.pop(context, true);
        }
      } else {
        throw Exception('Failed to create query');
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Raise New Query', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFF5A7BFF),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildHeaderInfo(),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Query Title'),
                    TextFormField(
                      controller: _titleController,
                      onChanged: _onTitleChanged,
                      decoration: _inputDecoration('Briefly state your issue...'),
                      validator: (v) => v!.isEmpty ? 'Title is required' : null,
                    ),
                    if (_suggestedCategory != null) _buildSuggestionBadge(),
                    if (_suggestions.isNotEmpty) _buildSuggestions(),
                    const SizedBox(height: 20),
                    _buildLabel('Category'),
                    _buildDropdown(_category, _categories, (val) => setState(() => _category = val!)),
                    const SizedBox(height: 20),
                    _buildLabel('Priority'),
                    _buildDropdown(_priority, _priorities, (val) => setState(() => _priority = val!)),
                    const SizedBox(height: 20),
                    _buildLabel('Detailed Description'),
                    TextFormField(
                      controller: _descController,
                      maxLines: 5,
                      decoration: _inputDecoration('Describe your issue in detail...'),
                      validator: (v) => v!.isEmpty ? 'Description is required' : null,
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5A7BFF),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _isSubmitting
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text('Submit Ticket', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestionBadge() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? Colors.green.withOpacity(0.1) : Colors.green.shade50, 
        borderRadius: BorderRadius.circular(20), 
        border: Border.all(color: isDark ? Colors.green.withOpacity(0.3) : Colors.green.shade200)
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: 14, color: Colors.green),
          const SizedBox(width: 6),
          Text('Suggested: $_suggestedCategory', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green)),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => setState(() => _suggestedCategory = null),
            child: const Icon(Icons.close, size: 14, color: Colors.green),
          )
        ],
      ),
    );
  }

  Widget _buildHeaderInfo() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      color: isDark ? Colors.blue.withOpacity(0.05) : const Color(0xFF5A7BFF).withOpacity(0.05),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: isDark ? Colors.blue.shade300 : const Color(0xFF5A7BFF)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              'Our support team typically responds within 4-12 hours. Please provide as much detail as possible.',
              style: TextStyle(fontSize: 13, color: isDark ? Colors.blue.shade300 : const Color(0xFF5A7BFF), height: 1.4, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(padding: const EdgeInsets.only(bottom: 8.0, left: 4), child: Text(text, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black87)));
  }

  InputDecoration _inputDecoration(String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: isDark ? Colors.white60 : Colors.grey),
      filled: true,
      fillColor: isDark ? const Color(0xFF2C2C2C) : Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }

  Widget _buildDropdown(String value, List<String> items, Function(String?) onChanged) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: isDark ? const Color(0xFF2C2C2C) : Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.amber.withOpacity(0.1) : Colors.amber.shade50, 
        borderRadius: BorderRadius.circular(12), 
        border: Border.all(color: isDark ? Colors.amber.withOpacity(0.3) : Colors.amber.shade200)
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(Icons.lightbulb_outline, size: 16, color: isDark ? Colors.amber.shade300 : Colors.amber), const SizedBox(width: 8), Text('Related FAQs:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isDark ? Colors.amber.shade300 : Colors.amber))]),
          const SizedBox(height: 8),
          ..._suggestions.map((faq) => Padding(
            padding: const EdgeInsets.only(bottom: 6.0),
            child: Row(children: [Icon(Icons.arrow_right, size: 16, color: isDark ? Colors.amber.shade300 : Colors.amber), Expanded(child: Text(faq.question, style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis))]),
          )),
        ],
      ),
    );
  }
}
