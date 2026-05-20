import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/announcement_model.dart';

class AnnouncementCard extends StatelessWidget {
  final AnnouncementModel announcement;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final bool isAdminOrTeacher;

  const AnnouncementCard({
    super.key,
    required this.announcement,
    required this.onTap,
    this.onDelete,
    this.isAdminOrTeacher = false,
  });

  @override
  Widget build(BuildContext context) {
    final bool isCritical = announcement.priority == 'Critical';
    final bool isUrgent = announcement.priority == 'Urgent';
    final bool isPinned = announcement.type == 'Pinned';
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    Color bgColor = Theme.of(context).cardColor;
    Color accentColor = Theme.of(context).colorScheme.primary;
    IconData icon = Icons.notifications_none;

    if (isCritical) {
      bgColor = isDark ? const Color(0xFF451A1A) : const Color(0xFFFFF0F0);
      accentColor = Colors.redAccent;
      icon = Icons.error_outline;
    } else if (isUrgent) {
      bgColor = isDark ? const Color(0xFF452E1A) : const Color(0xFFFFF7EA);
      accentColor = Colors.orangeAccent;
      icon = Icons.warning_amber_rounded;
    } else if (isPinned) {
      accentColor = Theme.of(context).colorScheme.secondary;
      icon = Icons.push_pin_outlined;
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isCritical || isUrgent ? accentColor.withOpacity(0.3) : (isDark ? Colors.white10 : Colors.transparent),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              if (!announcement.isRead)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: accentColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, color: accentColor, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                announcement.creatorName,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white70 : Colors.grey.shade700,
                                ),
                              ),
                              Text(
                                DateFormat('dd MMM yyyy • hh:mm a').format(announcement.createdAt),
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isAdminOrTeacher && onDelete != null)
                          IconButton(
                            onPressed: onDelete,
                            icon: Icon(Icons.delete_outline, size: 20, color: isDark ? Colors.white30 : Colors.grey),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      announcement.title,
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      announcement.content,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: isDark ? Colors.white70 : Colors.black54,
                        height: 1.5,
                      ),
                    ),
                    if (announcement.filePath != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Row(
                          children: [
                            Icon(Icons.attachment, size: 16, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              "Attachment included",
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
