import 'package:flutter/material.dart';
import '../../models/support_model.dart';
import '../../services/support_api_service.dart';

class ManageSubcategoriesScreen extends StatefulWidget {
  const ManageSubcategoriesScreen({super.key});

  @override
  State<ManageSubcategoriesScreen> createState() => _ManageSubcategoriesScreenState();
}

class _ManageSubcategoriesScreenState extends State<ManageSubcategoriesScreen> {
  final SupportApiService _apiService = SupportApiService();
  final TextEditingController _nameController = TextEditingController();
  
  List<SupportSubcategory> _subcategories = [];
  bool _isLoading = true;
  String _selectedMainCategory = 'Academic';

  final List<String> _mainCategories = ['Academic', 'Technical', 'Administrative', 'Other'];

  @override
  void initState() {
    super.initState();
    _fetchSubcategories();
  }

  Future<void> _fetchSubcategories() async {
    setState(() => _isLoading = true);
    try {
      final subs = await _apiService.fetchSubcategories();
      setState(() {
        _subcategories = subs;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addCategory() async {
    if (_nameController.text.trim().isEmpty) return;

    final success = await _apiService.createSubcategory({
      'name': _nameController.text.trim(),
      'main_category': _selectedMainCategory,
    });

    if (success) {
      _nameController.clear();
      _fetchSubcategories();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added successfully')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        title: const Text('Manage Categories', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF5A7BFF),
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildAddForm(),
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Align(alignment: Alignment.centerLeft, child: Text('EXISTING SUBCATEGORIES', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.2))),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _subcategories.length,
                    itemBuilder: (context, index) {
                      final sub = _subcategories[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          title: Text(sub.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(sub.mainCategory, style: TextStyle(fontSize: 12, color: Colors.blue.shade700)),
                          trailing: const Icon(Icons.category_outlined, size: 20, color: Colors.grey),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddForm() {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Main Category', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 4),
                    DropdownButton<String>(
                      value: _selectedMainCategory,
                      isExpanded: true,
                      items: _mainCategories.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                      onChanged: (v) => setState(() => _selectedMainCategory = v!),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Subcategory Name', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 4),
                    TextField(
                      controller: _nameController,
                      decoration: const InputDecoration(hintText: 'e.g. Scholarship', border: UnderlineInputBorder()),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _addCategory,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5A7BFF),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Add Subcategory', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
