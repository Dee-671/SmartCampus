import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/support_model.dart';
import '../../services/support_api_service.dart';
import 'raise_query_screen.dart';
import 'query_details_screen.dart';
import 'manage_faq_screen.dart';
import 'manage_subcategories_screen.dart';
import 'widgets/faq_card.dart';
import 'widgets/support_empty_state.dart';
import 'widgets/still_need_help_card.dart';

class QueriesDashboardScreen extends StatefulWidget {
  const QueriesDashboardScreen({super.key});

  @override
  State<QueriesDashboardScreen> createState() => _QueriesDashboardScreenState();
}

class _QueriesDashboardScreenState extends State<QueriesDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final SupportApiService _apiService = SupportApiService();
  final ScrollController _faqScrollController = ScrollController();
  
  // State variables
  List<FAQModel> _faqs = [];
  List<QueryModel> _queries = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  String? _userId;
  String? _userRole;

  final List<String> _categories = ['All', 'Academic', 'Technical', 'Administrative', 'Other'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: 1); // Default to Knowledge Base (FAQs)
    _tabController.addListener(() => setState(() {}));
    _loadUserAndFetch();
  }

  Future<void> _loadUserAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('studentId');
    if (userId == null) return;
    setState(() {
      _userId = userId;
      _userRole = prefs.getString('userRole') ?? 'student';
    });
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      if (_searchQuery.isEmpty) {
        final faqs = await _apiService.fetchFAQs(
          category: _selectedCategory == 'All' ? '' : _selectedCategory,
          role: _userRole ?? 'student',
        );
        final queries = await _apiService.fetchQueries(
          userId: int.parse(_userId!),
          role: _userRole!,
        );
        setState(() {
          _faqs = faqs;
          _queries = queries;
        });
      } else {
        final results = await _apiService.searchSupport(_searchQuery, int.parse(_userId!), _userRole!);
        setState(() {
          _faqs = (results['faqs'] as List).map((e) => FAQModel.fromJson(e)).toList();
          _queries = (results['tickets'] as List).map((e) => QueryModel.fromJson({
            ...e,
            'category': 'Search Result',
            'description': '',
            'priority': 'Medium',
            'created_at': e['created_at'],
          })).toList();
        });
      }
    } catch (e) {
      debugPrint("Fetch Error: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _submitFeedback(int faqId, String type) async {
    if (_userId == null) return;
    final success = await _apiService.submitFAQFeedback(faqId, int.parse(_userId!), type);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thank you for your feedback!')));
      _fetchData(); 
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _faqScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isAdmin = _userRole == 'admin' || _userRole == 'teacher';

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Help Center', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : const Color(0xFF5A7BFF),
        elevation: 0,
        actions: [
          if (isAdmin)
            IconButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageSubcategoriesScreen())),
              icon: const Icon(Icons.category, color: Colors.white),
              tooltip: 'Manage Categories',
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(text: 'MY QUERIES'),
            Tab(text: 'KNOWLEDGE BASE'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildUnifiedSearchBar(),
          if (_tabController.index == 1) _buildCategoryFilter(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildQueriesList(),
                _buildFaqsList(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFab(isAdmin),
    );
  }

  Widget? _buildFab(bool isAdmin) {
    if (isAdmin && _tabController.index == 1) {
      return FloatingActionButton.extended(
        onPressed: () async {
          final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => const ManageFAQScreen()));
          if (res == true) _fetchData();
        },
        backgroundColor: const Color(0xFF5A7BFF),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add FAQ', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      );
    } else {
      return FloatingActionButton.extended(
        onPressed: () async {
          final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => const RaiseQueryScreen()));
          if (res == true) _fetchData();
        },
        backgroundColor: const Color(0xFF5A7BFF),
        icon: const Icon(Icons.create, color: Colors.white),
        label: const Text('Raise Query', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      );
    }
  }

  Widget _buildUnifiedSearchBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      color: isDark ? Colors.black26 : const Color(0xFF5A7BFF).withOpacity(0.05),
      child: TextField(
        onChanged: (v) {
          setState(() => _searchQuery = v);
          _fetchData();
        },
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        decoration: InputDecoration(
          hintText: _tabController.index == 1 ? 'Search FAQs...' : 'Search your tickets...',
          hintStyle: TextStyle(color: isDark ? Colors.white60 : Colors.grey),
          prefixIcon: Icon(Icons.search, color: isDark ? Colors.white70 : const Color(0xFF5A7BFF)),
          filled: true,
          fillColor: isDark ? const Color(0xFF2C2C2C) : Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (v) {
                setState(() => _selectedCategory = cat);
                _fetchData();
              },
              backgroundColor: isDark ? Colors.grey.shade900 : Colors.white,
              selectedColor: isDark ? Colors.blue.shade900 : const Color(0xFF5A7BFF),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade300)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFaqsList() {
    final bool isAdmin = _userRole == 'admin' || _userRole == 'teacher';
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_faqs.isEmpty) {
      return const SupportEmptyState(
        title: 'No FAQs found',
        subtitle: 'Try adjusting your search or category.',
      );
    }

    return ListView.builder(
      controller: _faqScrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _faqs.length + 1,
      itemBuilder: (context, index) {
        if (index == _faqs.length) {
          return StillNeedHelpCard(onContactSupport: () => _tabController.animateTo(0));
        }
        return FAQCard(
          faq: _faqs[index],
          isAdmin: isAdmin,
          onFeedback: _submitFeedback,
          onEdit: () => _editFaq(_faqs[index]),
          onDelete: () => _deleteFaq(_faqs[index]),
        );
      },
    );
  }

  Widget _buildQueriesList() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_queries.isEmpty) {
      return const SupportEmptyState(
        title: 'No tickets found',
        subtitle: 'You haven\'t raised any queries yet.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 24, right: 24, top: 20, bottom: 100),
      itemCount: _queries.length,
      itemBuilder: (context, index) {
        final query = _queries[index];
        final bool isLast = index == _queries.length - 1;
        final statusColor = _getStatusColor(query.status);
        
        return IntrinsicHeight(
          child: Row(
            children: [
              // Timeline Column
              Column(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(color: statusColor, width: 2),
                    ),
                    child: Center(
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                      ),
                    ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        color: Colors.grey.shade300,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 16),
              // Content Column
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: InkWell(
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (context) => QueryDetailsScreen(queryId: query.id)));
                      _fetchData();
                    },
                    onLongPress: () => _confirmDeleteQuery(query),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(isDark ? 0.2 : 0.03), blurRadius: 10, offset: const Offset(0, 4))],
                        border: isDark ? Border.all(color: Colors.white10) : Border.all(color: Colors.white),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  query.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold, 
                                    fontSize: 15,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: statusColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  query.status.toUpperCase(),
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                _formatTime(query.createdAt),
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                              ),
                              if (_userRole == 'admin' || _userRole == 'teacher') ...[
                                const Spacer(),
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                                  onPressed: () => _confirmDeleteQuery(query),
                                ),
                              ]
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending': return Colors.redAccent;
      case 'In Progress': return Colors.orange;
      case 'Resolved': return Colors.green;
      case 'Closed': return Colors.grey;
      default: return Colors.blue;
    }
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays > 0) return '${dt.day}/${dt.month}';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  Future<void> _editFaq(FAQModel faq) async {
    final res = await Navigator.push(context, MaterialPageRoute(builder: (context) => ManageFAQScreen(faq: faq)));
    if (res == true) _fetchData();
  }

  Future<void> _deleteFaq(FAQModel faq) async {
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
      final success = await _apiService.deleteFAQ(faq.id);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('FAQ deleted successfully')));
        _fetchData();
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to delete FAQ')));
      }
    }
  }

  Future<void> _confirmDeleteQuery(QueryModel query) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Ticket?'),
        content: Text('Are you sure you want to delete "${query.title}"?'),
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
      final success = await _apiService.deleteQuery(query.id);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket deleted successfully')));
        _fetchData();
      } else {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to delete ticket')));
      }
    }
  }
}
