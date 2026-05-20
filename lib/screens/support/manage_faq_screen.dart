import 'package:flutter/material.dart';
import '../../models/support_model.dart';
import '../../services/support_api_service.dart';

class ManageFAQScreen extends StatefulWidget {
  final FAQModel? faq;
  const ManageFAQScreen({super.key, this.faq});

  @override
  State<ManageFAQScreen> createState() => _ManageFAQScreenState();
}

class _ManageFAQScreenState extends State<ManageFAQScreen> {
  final _formKey = GlobalKey<FormState>();
  final _questionController = TextEditingController();
  final _answerController = TextEditingController();
  final SupportApiService _apiService = SupportApiService();

  String _category = 'Academic';
  int? _subcategoryId;
  String _visibility = 'all';
  bool _isImportant = false;
  bool _isTrending = false;
  bool _isLoading = false;
  List<SupportSubcategory> _subcategories = [];

  final List<String> _categories = ['Academic', 'Technical', 'Administrative', 'Other'];
  final List<String> _visibilities = ['all', 'student', 'teacher'];

  @override
  void initState() {
    super.initState();
    if (widget.faq != null) {
      _questionController.text = widget.faq!.question;
      _answerController.text = widget.faq!.answer;
      _category = widget.faq!.category;
      _subcategoryId = widget.faq!.subcategoryId;
      _visibility = widget.faq!.roleVisibility;
      _isImportant = widget.faq!.isImportant;
      _isTrending = widget.faq!.isTrending;
    }
    _fetchSubcategories();
  }

  Future<void> _fetchSubcategories() async {
    try {
      final subs = await _apiService.fetchSubcategories(mainCategory: _category);
      setState(() {
        _subcategories = subs;
        if (!_subcategories.any((s) => s.id == _subcategoryId)) {
          _subcategoryId = null;
        }
      });
    } catch (_) {}
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final data = {
      'id': widget.faq?.id,
      'question': _questionController.text,
      'answer': _answerController.text,
      'category': _category,
      'subcategory_id': _subcategoryId,
      'role_visibility': _visibility,
      'is_important': _isImportant ? 1 : 0,
      'is_trending': _isTrending ? 1 : 0,
    };

    bool success;
    if (widget.faq == null) {
      success = await _apiService.createFAQ(data);
    } else {
      success = await _apiService.updateFAQ(data);
    }

    setState(() => _isLoading = false);
    if (success) {
      if (mounted) Navigator.pop(context, true);
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to save FAQ')));
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete FAQ?'),
        content: const Text('Are you sure you want to delete this FAQ? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isLoading = true);
      final success = await _apiService.deleteFAQ(widget.faq!.id);
      setState(() => _isLoading = false);
      if (success) {
        if (mounted) Navigator.pop(context, true);
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to delete FAQ')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.faq == null ? 'Add FAQ' : 'Edit FAQ', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF5A7BFF),
        elevation: 0,
        actions: [
          if (widget.faq != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white),
              onPressed: _delete,
              tooltip: 'Delete FAQ',
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel('Question'),
              TextFormField(
                controller: _questionController,
                decoration: _inputDecoration('Enter question...'),
                validator: (v) => v!.isEmpty ? 'Question required' : null,
              ),
              const SizedBox(height: 20),
              _buildLabel('Category'),
              _buildDropdown(_category, _categories, (val) {
                setState(() => _category = val!);
                _fetchSubcategories();
              }),
              const SizedBox(height: 20),
              _buildLabel('Subcategory (Optional)'),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: _subcategoryId,
                    isExpanded: true,
                    hint: const Text('Select Subcategory'),
                    items: [
                      ..._subcategories.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))),
                      const DropdownMenuItem(
                        value: -1,
                        child: Text('+ Add New Subcategory', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                      ),
                    ],
                    onChanged: (val) {
                      if (val == -1) {
                        _showAddSubcategoryDialog();
                      } else {
                        setState(() => _subcategoryId = val);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _buildLabel('Role Visibility'),
              _buildDropdown(_visibility, _visibilities, (val) => setState(() => _visibility = val!)),
              const SizedBox(height: 20),
              _buildLabel('Answer'),
              TextFormField(
                controller: _answerController,
                maxLines: 8,
                decoration: _inputDecoration('Enter answer...'),
                validator: (v) => v!.isEmpty ? 'Answer required' : null,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Important', style: TextStyle(fontSize: 14)),
                      value: _isImportant,
                      onChanged: (v) => setState(() => _isImportant = v!),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  Expanded(
                    child: CheckboxListTile(
                      title: const Text('Trending', style: TextStyle(fontSize: 14)),
                      value: _isTrending,
                      onChanged: (v) => setState(() => _isTrending = v!),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5A7BFF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('Save FAQ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(padding: const EdgeInsets.only(bottom: 8.0), child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)));
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    );
  }

  Widget _buildDropdown(String value, List<String> items, Function(String?) onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Future<void> _showAddSubcategoryDialog() async {
    final TextEditingController newSubController = TextEditingController();
    bool isAdding = false;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: const Text('Add New Subcategory'),
          content: TextField(
            controller: newSubController,
            decoration: InputDecoration(
              hintText: 'Enter subcategory name',
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: isAdding ? null : () async {
                final name = newSubController.text.trim();
                if (name.isEmpty) return;

                setStateDialog(() => isAdding = true);
                
                final success = await _apiService.createSubcategory({
                  'name': name,
                  'main_category': _category,
                });

                if (success) {
                  // Fetch updated subcategories
                  await _fetchSubcategories();
                  
                  // Auto-select the newly added subcategory
                  if (mounted) {
                    setState(() {
                      final newSub = _subcategories.firstWhere((s) => s.name.toLowerCase() == name.toLowerCase(), orElse: () => _subcategories.last);
                      _subcategoryId = newSub.id;
                    });
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Subcategory added and selected')));
                  }
                } else {
                  setStateDialog(() => isAdding = false);
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to add subcategory')));
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5A7BFF)),
              child: isAdding ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text('Add', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
