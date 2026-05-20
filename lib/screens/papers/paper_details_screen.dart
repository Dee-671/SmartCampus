import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../models/question_paper_model.dart';
import '../../services/question_paper_service.dart';
import 'upload_paper_screen.dart';
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_config.dart';

class PaperDetailsScreen extends StatefulWidget {
  final QuestionPaper paper;
  const PaperDetailsScreen({super.key, required this.paper});

  @override
  _PaperDetailsScreenState createState() => _PaperDetailsScreenState();
}

class _PaperDetailsScreenState extends State<PaperDetailsScreen> {
  final QuestionPaperService _paperService = QuestionPaperService();
  bool _isBookmarked = false;
  String _userRole = 'student';
  bool _isVerifying = false;

  @override
  void initState() {
    super.initState();
    _checkRole();
    _paperService.incrementAccess(widget.paper.id);
  }

  Future<void> _checkRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _userRole = prefs.getString('userRole') ?? 'student';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(color: Colors.black87),
        actions: [
          if (_userRole == 'teacher')
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: Colors.indigo),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => UploadPaperScreen(paper: widget.paper)),
                ).then((updated) {
                  if (updated == true) {
                    Navigator.pop(context, true); // Pop to list to refresh
                  }
                });
              },
            ),
          IconButton(
            icon: Icon(_isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded, color: Colors.indigo),
            onPressed: () {
              setState(() => _isBookmarked = !_isBookmarked);
              _paperService.toggleBookmark(widget.paper.id);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSourceHeader(),
            const SizedBox(height: 24),
            Text(
              widget.paper.title,
              style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            const SizedBox(height: 8),
            Text(
              "${widget.paper.subjectName} (${widget.paper.subjectCode})",
              style: GoogleFonts.inter(fontSize: 16, color: Colors.indigo, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 24),
            _buildInfoGrid(),
            const SizedBox(height: 32),
            _buildConfidenceSection(),
            const SizedBox(height: 32),
            if (widget.paper.filePath != null) _buildDownloadSection(),
            if (widget.paper.content != null) _buildManualContentPreview(),
            const SizedBox(height: 40),
            if (_userRole == 'teacher' && !widget.paper.isVerified) _buildVerificationAction(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSourceHeader() {
    Color color = _getSourceColor(widget.paper.sourceType);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_getSourceIcon(widget.paper.sourceType), size: 14, color: color),
              const SizedBox(width: 8),
              Text(
                widget.paper.sourceType.toUpperCase(),
                style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w800, color: color, letterSpacing: 0.5),
              ),
            ],
          ),
        ),
        const Spacer(),
        if (widget.paper.isVerified)
          Row(
            children: [
              const Icon(Icons.verified_rounded, color: Colors.green, size: 18),
              const SizedBox(width: 4),
              Text("Verified", style: GoogleFonts.inter(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 13)),
            ],
          ),
      ],
    );
  }

  Widget _buildInfoGrid() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        childAspectRatio: 2.5,
        children: [
          _buildInfoItem("Year", widget.paper.year.toString(), Icons.calendar_today_rounded),
          _buildInfoItem("Semester", widget.paper.semester.toString(), Icons.school_rounded),
          _buildInfoItem("Max Marks", widget.paper.totalMarks.toString(), Icons.assignment_rounded),
          _buildInfoItem("Duration", "${widget.paper.durationMinutes} min", Icons.timer_rounded),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey.shade400),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(label, style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade500)),
            Text(value, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
          ],
        ),
      ],
    );
  }

  Widget _buildConfidenceSection() {
    double confidence = widget.paper.confidenceLevel;
    Color color = confidence > 0.8 ? Colors.green : (confidence > 0.6 ? Colors.orange : Colors.red);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text("Data Confidence", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold)),
            Text("${(confidence * 100).toInt()}%", style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: confidence,
            minHeight: 10,
            backgroundColor: color.withOpacity(0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _getConfidenceMessage(widget.paper.sourceType, widget.paper.isVerified),
          style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600, height: 1.5),
        ),
      ],
    );
  }

  String _getConfidenceMessage(String source, bool verified) {
    if (source == 'Teacher') return "Directly uploaded by institutional faculty. Highly reliable.";
    if (source == 'External') {
      return verified 
        ? "Imported from open source and verified by institutional faculty." 
        : "Imported from external platform. Please cross-verify with syllabus.";
    }
    return verified 
      ? "AI generated and audited by institutional faculty." 
      : "AI generated practice paper. Might contain errors or irrelevant topics.";
  }

  Widget _buildDownloadSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.indigo,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.indigo.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: Column(
        children: [
          const Icon(Icons.picture_as_pdf_rounded, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          Text(
            AppConfig.isImage(widget.paper.filePath) ? "Original Image Available" : "Original PDF Available",
            style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 24),
          if (widget.paper.filePath != null && AppConfig.isImage(widget.paper.filePath))
            Padding(
              padding: const EdgeInsets.only(bottom: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: GestureDetector(
                  onTap: () => _showFullscreenImage(context, AppConfig.getFileUrl(widget.paper.filePath)),
                  child: Image.network(
                    AppConfig.getFileUrl(widget.paper.filePath),
                    fit: BoxFit.contain,
                    errorBuilder: (ctx, err, stack) => Container(
                      height: 150,
                      width: double.infinity,
                      color: Colors.grey[100],
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.broken_image_rounded, color: Colors.grey, size: 48),
                          const SizedBox(height: 8),
                          Text(
                            "Preview unavailable\nTap 'Download' to view", 
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ElevatedButton.icon(
            onPressed: () async {
              final urlStr = AppConfig.getFileUrl(widget.paper.filePath);
              if (urlStr.isEmpty) return;
              
              final Uri url = Uri.parse(urlStr);
              try {
                // Clear any existing snackbar before launching
                ScaffoldMessenger.of(context).clearSnackBars();
                
                // Some Android versions/configs fail canLaunchUrl even if they can launch.
                // We'll try to launch directly if it's a standard web URL.
                bool launched = false;
                if (await canLaunchUrl(url)) {
                  launched = await launchUrl(url, mode: LaunchMode.externalApplication);
                } else if (urlStr.startsWith('http')) {
                  // Fallback for some OS versions
                  launched = await launchUrl(url, mode: LaunchMode.externalApplication);
                }

                if (!launched) {
                  throw "No browser found to handle this file.";
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text("Download Error: $e"),
                      backgroundColor: Colors.redAccent,
                      behavior: SnackBarBehavior.floating,
                      action: SnackBarAction(
                        label: "COPY URL",
                        textColor: Colors.white,
                        onPressed: () {
                          // You could add clipboard support here if needed
                        },
                      ),
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.download_rounded, color: Colors.indigo),
            label: Text(
              AppConfig.isImage(widget.paper.filePath) ? "Open Image" : "Download Paper",
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.indigo,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManualContentPreview() {
    dynamic content = json.decode(widget.paper.content!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Paper Preview", style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (content is List)
                ...content.take(3).map((q) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text("Q: ${q['question_text']}", style: GoogleFonts.inter(fontSize: 14)),
                )).toList(),
              if (content is Map)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(content['info'] ?? "Metadata available. See full structure.", style: GoogleFonts.inter(fontSize: 14, fontStyle: FontStyle.italic, color: Colors.grey.shade700)),
                ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () {},
                  child: const Text("View Full Paper Structure"),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerificationAction() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.yellow.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.orange.withOpacity(0.3))),
      child: Column(
        children: [
          Text("Teacher Verification Required", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.orange.shade900)),
          const SizedBox(height: 8),
          Text("This paper was imported or AI-generated. Verify it to increase student confidence.", textAlign: TextAlign.center, style: GoogleFonts.inter(fontSize: 13, color: Colors.orange.shade800)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isVerifying ? null : () async {
                setState(() => _isVerifying = true);
                bool success = await _paperService.verifyPaper(widget.paper.id);
                setState(() => _isVerifying = false);
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Paper verified successfully!"), backgroundColor: Colors.green));
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isVerifying ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text("Verify Now"),
            ),
          ),
        ],
      ),
    );
  }

  Color _getSourceColor(String source) {
    switch (source) {
      case 'Teacher': return Colors.indigo;
      case 'External': return Colors.blue;
      case 'AI': return Colors.purple;
      default: return Colors.grey;
    }
  }

  IconData _getSourceIcon(String source) {
    switch (source) {
      case 'Teacher': return Icons.folder_shared_rounded;
      case 'External': return Icons.public_rounded;
      case 'AI': return Icons.auto_awesome_rounded;
      default: return Icons.description_rounded;
    }
  }

  void _showFullscreenImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          alignment: Alignment.center,
          children: [
            InteractiveViewer(
              minScale: 0.5,
              maxScale: 4.0,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return Center(child: CircularProgressIndicator(value: progress.expectedTotalBytes != null ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes! : null));
                },
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: CircleAvatar(
                backgroundColor: Colors.white.withOpacity(0.3),
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
