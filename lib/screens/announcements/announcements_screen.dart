import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/announcement_service.dart';
import '../../models/announcement_model.dart';
import '../../widgets/announcement_card.dart';
import 'create_announcement_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_config.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> with SingleTickerProviderStateMixin {
  final AnnouncementService _service = AnnouncementService();
  late TabController _tabController;
  List<AnnouncementModel> _announcements = [];
  bool _isLoading = true;
  String _userRole = 'student';
  String? _currUserId;
  int? _userSemester;
  bool get _canCreate => _userRole.toLowerCase().trim() == 'admin' || _userRole.toLowerCase().trim() == 'teacher';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadUserRole();
    _fetchData();
  }

  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userRole = prefs.getString("userRole") ?? 'student';
      _currUserId = prefs.getString("studentId");
      _userSemester = prefs.getInt("userSemester");
    });
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    // For students, strictly filter by their current semester
    final data = await _service.fetchAnnouncements(semester: _userRole == 'student' ? _userSemester : null);
    if (mounted) {
      setState(() {
        _announcements = data;
        _isLoading = false;
      });
    }
  }

  List<AnnouncementModel> _getFilteredAnnouncements(int index) {
    if (index == 1) { // Academic
      return _announcements.where((a) => a.type == 'Academic').toList();
    } else if (index == 2) { // Urgent
      return _announcements.where((a) => a.priority == 'Urgent' || a.priority == 'Critical').toList();
    }
    return _announcements; // All
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          "Announcements",
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _fetchData,
            icon: const Icon(Icons.refresh),
          ),
          if (_canCreate)
            IconButton(
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreateAnnouncementScreen()),
                );
                if (result == true) _fetchData();
              },
              icon: const Icon(Icons.add_circle_outline, color: Colors.blueAccent),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Theme.of(context).colorScheme.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: Theme.of(context).colorScheme.primary,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: "All"),
            Tab(text: "Academic"),
            Tab(text: "Urgent"),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildList(0),
                _buildList(1),
                _buildList(2),
              ],
            ),
    );
  }

  Widget _buildList(int filterIndex) {
    final list = _getFilteredAnnouncements(filterIndex);

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.campaign_outlined, size: 80, color: Colors.grey.withOpacity(0.2)),
            const SizedBox(height: 16),
            Text(
              "No announcements found",
              style: GoogleFonts.inter(color: Colors.grey, fontSize: 16),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final a = list[index];
          return AnnouncementCard(
            announcement: a,
            isAdminOrTeacher: _canCreate,
            onTap: () => _showDetail(a),
            onDelete: () => _confirmDelete(a.id),
          );
        },
      ),
    );
  }

  void _showDetail(AnnouncementModel announcement) {
    if (!announcement.isRead) {
      _service.markAsRead(announcement.id).then((_) => _fetchData());
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollController,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      announcement.type,
                      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blueAccent),
                    ),
                  ),
                  const Spacer(),
                  if (announcement.priority != 'Normal')
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: announcement.priority == 'Critical' ? Colors.red.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        announcement.priority,
                        style: GoogleFonts.inter(
                          fontSize: 12, 
                          fontWeight: FontWeight.bold, 
                          color: announcement.priority == 'Critical' ? Colors.red : Colors.orange
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                announcement.title,
                style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                "Posted by ${announcement.creatorName} • ${DateFormat('MMM dd, yyyy').format(announcement.createdAt)}",
                style: GoogleFonts.inter(color: Colors.grey, fontSize: 14),
              ),
              const Divider(height: 32),
              Text(
                announcement.content,
                style: GoogleFonts.inter(fontSize: 16, height: 1.6, color: Theme.of(context).textTheme.bodyLarge?.color),
              ),
              if (announcement.filePath != null) ...[
                const SizedBox(height: 32),
                // Show Image Preview if it's an image
                if (AppConfig.isImage(announcement.filePath))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(
                        AppConfig.getFileUrl(announcement.filePath),
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Column(
                            children: [
                              Icon(Icons.broken_image, color: Colors.grey, size: 40),
                              SizedBox(height: 8),
                              Text("Could not load image preview", style: TextStyle(color: Colors.grey, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ElevatedButton.icon(
                  onPressed: () async {
                    final urlStr = AppConfig.getFileUrl(announcement.filePath);
                    if (urlStr.isEmpty) return;
                    
                    final url = Uri.parse(urlStr);
                    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Could not open attachment'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.download),
                  label: const Text("Download Attachment"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Announcement?"),
        content: const Text("Are you sure you want to remove this announcement forever?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await _service.deleteAnnouncement(id);
              if (ok) _fetchData();
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
