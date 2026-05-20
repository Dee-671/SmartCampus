import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/support_model.dart';
import '../../services/support_api_service.dart';

class QueryDetailsScreen extends StatefulWidget {
  final int queryId;
  const QueryDetailsScreen({super.key, required this.queryId});

  @override
  State<QueryDetailsScreen> createState() => _QueryDetailsScreenState();
}

class _QueryDetailsScreenState extends State<QueryDetailsScreen> {
  final SupportApiService _apiService = SupportApiService();
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  QueryModel? _query;
  List<QueryMessage> _messages = [];
  List<QueryHistoryEntry> _history = [];
  bool _isLoading = true;
  String? _userId;
  String? _userRole;

  @override
  void initState() {
    super.initState();
    _loadUserAndFetch();
  }

  Future<void> _loadUserAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userId = prefs.getString('studentId');
      _userRole = prefs.getString('userRole') ?? 'student';
    });
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    setState(() => _isLoading = true);
    try {
      final data = await _apiService.fetchQueryDetails(widget.queryId);
      setState(() {
        _query = QueryModel.fromJson(data);
        _messages = (data['messages'] as List).map((m) => QueryMessage.fromJson(m)).toList();
        _history = (data['history'] as List).map((h) => QueryHistoryEntry.fromJson(h)).toList();
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_msgController.text.trim().isEmpty || _userId == null) return;

    final msg = _msgController.text.trim();
    _msgController.clear();

    try {
      final success = await _apiService.postMessage(
        queryId: widget.queryId,
        senderId: int.parse(_userId!),
        message: msg,
      );
      if (success) _fetchDetails();
    } catch (_) {}
  }

  Future<void> _markAsResolved() async {
    if (_userId == null) return;
    try {
      final success = await _apiService.updateStatus(
        queryId: widget.queryId,
        status: 'Resolved',
        performedBy: int.parse(_userId!),
        summary: 'Resolved by ${_userRole == 'admin' ? 'Admin' : 'Teacher'}',
      );
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ticket marked as resolved')));
        _fetchDetails();
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to update status')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_isLoading ? 'Loading...' : 'Query #${widget.queryId}', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).appBarTheme.foregroundColor)),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildStatusBanner(),
                Expanded(
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildTicketHeader(),
                      const SizedBox(height: 24),
                      _buildTimeline(),
                      const SizedBox(height: 32),
                      const Center(child: Text('COMMUNICATION LOG', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5))),
                      const SizedBox(height: 16),
                      ..._messages.map((m) => _buildMessageBubble(m)),
                      if (_query?.status == 'Resolved') _buildResolutionSummary(),
                    ],
                  ),
                ),
                if (_query?.status != 'Closed') _buildChatInput(),
              ],
            ),
    );
  }

  Widget _buildStatusBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: _getStatusColor(_query!.status).withOpacity(0.1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.info_outline, size: 16, color: _getStatusColor(_query!.status)),
          const SizedBox(width: 8),
          Text(
            'Current Status: ${_query!.status}',
            style: TextStyle(fontWeight: FontWeight.bold, color: _getStatusColor(_query!.status), fontSize: 13),
          ),
          if ((_userRole == 'admin' || _userRole == 'teacher') && _query!.status != 'Resolved' && _query!.status != 'Closed') ...[
            const Spacer(),
            TextButton(
              onPressed: _markAsResolved,
              style: TextButton.styleFrom(
                backgroundColor: Colors.green.withOpacity(0.2),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Mark Resolved', style: TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildTicketHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildCategoryBadge(_query!.category),
              const Spacer(),
              _buildPriorityBadge(_query!.priority),
            ],
          ),
          const SizedBox(height: 16),
          Text(_query!.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(_query!.description, style: TextStyle(fontSize: 14, color: Colors.grey.shade700, height: 1.5)),
          const Divider(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildInfoItem('Raised By', _query!.raisedByName ?? 'User'),
              _buildInfoItem('Raised On', _formatDate(_query!.createdAt)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildTimeline() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('STATUS TIMELINE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
        const SizedBox(height: 16),
        ..._history.map((h) => _buildTimelineItem(h)),
      ],
    );
  }

  Widget _buildTimelineItem(QueryHistoryEntry entry) {
    return IntrinsicHeight(
      child: Row(
        children: [
          Column(
            children: [
              Container(width: 12, height: 12, decoration: BoxDecoration(color: _getStatusColor(entry.action), shape: BoxShape.circle)),
              Expanded(child: Container(width: 2, color: Colors.grey.shade300)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(entry.action, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      const Spacer(),
                      Text(_formatTime(entry.timestamp), style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('Updated by ${entry.performedByName}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                  if (entry.remarks != null) ...[
                    const SizedBox(height: 4),
                    Text('Note: ${entry.remarks}', style: TextStyle(fontSize: 12, color: Colors.grey.shade500, fontStyle: FontStyle.italic)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(QueryMessage m) {
    bool isMe = m.senderId == int.parse(_userId!);
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
        decoration: BoxDecoration(
          color: isMe ? Theme.of(context).primaryColor : Theme.of(context).cardColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(16),
          ),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 5)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) Text(m.senderName ?? 'Support', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade400)),
            if (!isMe) const SizedBox(height: 4),
            Text(m.message, style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 14)),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(_formatTime(m.timestamp), style: TextStyle(fontSize: 10, color: isMe ? Colors.white.withOpacity(0.7) : Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResolutionSummary() {
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.green.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.check_circle_outline, color: Colors.green, size: 20),
              const SizedBox(width: 8),
              const Text('Resolution Summary', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green, fontSize: 14)),
              const Spacer(),
              Text('Resolved on ${_formatDate(_query!.resolvedAt!)}', style: const TextStyle(fontSize: 11, color: Colors.green)),
            ],
          ),
          const SizedBox(height: 12),
          Text(_query!.resolutionSummary ?? 'Issue fixed. Closing ticket.', style: TextStyle(fontSize: 13, color: Colors.green.shade900)),
          const SizedBox(height: 4),
          Text('- Resolved by ${_query!.resolvedByName}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green.shade800)),
        ],
      ),
    );
  }

  Widget _buildChatInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _msgController,
              decoration: InputDecoration(
                hintText: 'Type your message...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                filled: true,
                fillColor: Theme.of(context).scaffoldBackgroundColor,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
            ),
          ),
          const SizedBox(width: 12),
          FloatingActionButton(
            mini: true,
            onPressed: _sendMessage,
            backgroundColor: const Color(0xFF5A7BFF),
            child: const Icon(Icons.send, color: Colors.white, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBadge(String cat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
      child: Text(cat, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue.shade700)),
    );
  }

  Widget _buildPriorityBadge(String prio) {
    Color color = Colors.blue;
    if (prio == 'Urgent') color = Colors.red;
    if (prio == 'High') color = Colors.orange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(Icons.flag, size: 10, color: color),
          const SizedBox(width: 4),
          Text(prio, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Pending': return Colors.red;
      case 'In Progress': return Colors.orange;
      case 'Resolved': return Colors.green;
      case 'Closed': return Colors.grey;
      case 'Created': return Colors.blue;
      default: return Colors.blue;
    }
  }

  String _formatDate(DateTime dt) => '${dt.day}/${dt.month}/${dt.year}';
  String _formatTime(DateTime dt) => '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
}
