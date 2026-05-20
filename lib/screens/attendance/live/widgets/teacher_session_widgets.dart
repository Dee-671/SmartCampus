import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SessionInfoCard extends StatelessWidget {
  final bool isDark;
  final String? selectedClass;
  const SessionInfoCard({
    super.key,
    required this.isDark,
    this.selectedClass,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark 
            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)] 
            : [const Color(0xFF1A237E), const Color(0xFF3949AB)], 
          begin: Alignment.topLeft, 
          end: Alignment.bottomRight
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.withOpacity(isDark ? 0.1 : 0.3), 
            blurRadius: 15, 
            offset: const Offset(0, 8)
          )
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.location_on, color: Colors.white, size: 40),
          const SizedBox(height: 12),
          const Text(
            "Geofencing Attendance", 
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)
          ),
          const SizedBox(height: 8),
          Text(
            "Target Class: ${selectedClass ?? 'Not Selected'}", 
            style: const TextStyle(
              color: Colors.white, 
              fontWeight: FontWeight.w500, 
              backgroundColor: Colors.white10
            )
          ),
          const SizedBox(height: 8),
          const Text(
            "Start a live session to allow students within your range to mark their presence.", 
            textAlign: TextAlign.center, 
            style: TextStyle(color: Colors.white70, fontSize: 14)
          ),
        ],
      ),
    );
  }
}

class MarkingModeToggle extends StatelessWidget {
  final bool isDark;
  final String currentMode;
  final Function(String) onModeChanged;

  const MarkingModeToggle({
    super.key,
    required this.isDark,
    required this.currentMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Marking Mode", 
          style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _ModeOption(
                title: "Strict", 
                sub: "GPS Required", 
                selected: currentMode == 'Strict', 
                isDark: isDark, 
                onTap: () => onModeChanged('Strict')
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ModeOption(
                title: "Relaxed", 
                sub: "Timer Only", 
                selected: currentMode == 'Relaxed', 
                isDark: isDark, 
                onTap: () => onModeChanged('Relaxed')
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ModeOption extends StatelessWidget {
  final String title;
  final String sub;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _ModeOption({
    required this.title,
    required this.sub,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: selected 
            ? const Color(0xFF1A237E) 
            : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? Colors.transparent : (isDark ? Colors.white10 : Colors.grey.shade300)
          ),
        ),
        child: Column(
          children: [
            Text(
              title, 
              style: TextStyle(
                color: selected ? Colors.white : (isDark ? Colors.white : Colors.black), 
                fontWeight: FontWeight.bold
              )
            ),
            Text(
              sub, 
              style: TextStyle(
                color: selected ? Colors.white70 : (isDark ? Colors.white38 : Colors.grey), 
                fontSize: 10
              )
            ),
          ],
        ),
      ),
    );
  }
}

class SessionTimerDisplay extends StatelessWidget {
  final Duration remainingTime;
  final int totalDurationMinutes;
  final bool isDark;

  const SessionTimerDisplay({
    super.key,
    required this.remainingTime,
    required this.totalDurationMinutes,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final minutes = remainingTime.inMinutes;
    final seconds = remainingTime.inSeconds % 60;
    final progress = totalDurationMinutes > 0 
      ? remainingTime.inSeconds / (totalDurationMinutes * 60) 
      : 0.0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.1), 
            blurRadius: 20, 
            offset: const Offset(0, 10)
          )
        ],
      ),
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 150,
                height: 150,
                child: CircularProgressIndicator(
                  value: progress,
                  strokeWidth: 12,
                  backgroundColor: isDark ? Colors.white10 : Colors.grey.shade100,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    minutes < 2 ? Colors.redAccent : Colors.indigo
                  ),
                ),
              ),
              Column(
                children: [
                  Text(
                    "${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}",
                    style: GoogleFonts.robotoMono(
                      fontSize: 36, 
                      fontWeight: FontWeight.bold, 
                      color: isDark ? Colors.white : Colors.black87
                    ),
                  ),
                  Text(
                    "REMAINING", 
                    style: TextStyle(
                      fontSize: 10, 
                      letterSpacing: 2, 
                      fontWeight: FontWeight.w900, 
                      color: isDark ? Colors.white38 : Colors.grey
                    )
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class StatusMiniItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const StatusMiniItem({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 20),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
      ],
    );
  }
}

class VerificationBadge extends StatelessWidget {
  final String type;

  const VerificationBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    Color color = Colors.green;
    String label = "Verified";
    IconData icon = Icons.verified;

    if (type == 'TIME') {
      color = Colors.orange;
      label = "Time-only";
      icon = Icons.timer_outlined;
    } else if (type == 'MANUAL') {
      color = Colors.blue;
      label = "Manual";
      icon = Icons.edit_note;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1), 
        borderRadius: BorderRadius.circular(4), 
        border: Border.all(color: color.withOpacity(0.3))
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class PulseAnimation extends StatefulWidget {
  final Widget child;
  const PulseAnimation({super.key, required this.child});

  @override
  State<PulseAnimation> createState() => _PulseAnimationState();
}

class _PulseAnimationState extends State<PulseAnimation> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.5, end: 1.0).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _animation, child: widget.child);
  }
}

class ActiveSessionHeader extends StatelessWidget {
  final bool isDark;
  final String? selectedSubject;
  final String? selectedClass;
  final Duration remainingTime;
  final String formattedTime;
  final Widget extensionControls;

  const ActiveSessionHeader({
    super.key,
    required this.isDark,
    this.selectedSubject,
    this.selectedClass,
    required this.remainingTime,
    required this.formattedTime,
    required this.extensionControls,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFF1A237E),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(30), 
          bottomRight: Radius.circular(30)
        ),
      ),
      child: Column(
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PulseAnimation(child: Icon(Icons.circle, color: Colors.red, size: 12)),
              SizedBox(width: 8),
              Text(
                "LIVE SESSION ACTIVE", 
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2)
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              StatusMiniItem(
                icon: Icons.subject, 
                label: "Subject", 
                value: selectedSubject ?? "N/A"
              ),
              StatusMiniItem(
                icon: Icons.group, 
                label: "Class", 
                value: selectedClass ?? "N/A"
              ),
              StatusMiniItem(
                icon: Icons.timer, 
                label: "Remaining", 
                value: formattedTime
              ),
            ],
          ),
          const SizedBox(height: 24),
          extensionControls,
        ],
      ),
    );
  }
}

class AttendanceListView extends StatelessWidget {
  final bool isDark;
  final List<dynamic> attendanceList;
  final Function(String studentId)? onDelete;

  const AttendanceListView({
    super.key,
    required this.isDark,
    required this.attendanceList,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    if (attendanceList.isEmpty) {
      return Center(
        child: Text(
          "Waiting for students to mark attendance...", 
          style: TextStyle(
            color: isDark ? Colors.white38 : Colors.grey, 
            fontStyle: FontStyle.italic
          )
        )
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: attendanceList.length,
      itemBuilder: (context, index) {
        final item = attendanceList[index];
        final double? distRaw = double.tryParse(item['distance']?.toString() ?? '');
        String distStr = "N/A";
        if (distRaw != null) {
          distStr = distRaw > 1000 
              ? "${(distRaw / 1000).toStringAsFixed(1)}km" 
              : "${distRaw.toStringAsFixed(0)}m";
        }

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15), 
            side: BorderSide(color: isDark ? Colors.white10 : Colors.grey.shade200)
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isDark ? Colors.indigo.withOpacity(0.1) : const Color(0xFFE8EAF6), 
              child: const Icon(Icons.person, color: Color(0xFF1A237E))
            ),
            title: Text(
              item['student_name'] ?? "Student", 
              style: TextStyle(
                fontWeight: FontWeight.bold, 
                color: isDark ? Colors.white : Colors.black87
              )
            ),
            subtitle: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  "Dist: $distStr", 
                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.black54)
                ),
                VerificationBadge(type: item['verification_type'] ?? 'GPS'),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle, color: Colors.green),
                if (onDelete != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                    onPressed: () => onDelete!(item['student_id'].toString()),
                    tooltip: "Remove Attendance",
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class ExtensionControls extends StatelessWidget {
  final bool isExtending;
  final VoidCallback onExtend2;
  final VoidCallback onExtend5;

  const ExtensionControls({
    super.key,
    required this.isExtending,
    required this.onExtend2,
    required this.onExtend5,
  });

  @override
  Widget build(BuildContext context) {
    return isExtending 
      ? const SizedBox(
          height: 32,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)),
              SizedBox(width: 12),
              Text("Updating...", style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        )
      : Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Extend: ", style: TextStyle(color: Colors.white70, fontSize: 12)),
            _ExtendButton(label: "+2 min", onPressed: onExtend2),
            const SizedBox(width: 8),
            _ExtendButton(label: "+5 min", onPressed: onExtend5),
          ],
        );
  }
}

class _ExtendButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _ExtendButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 32,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white.withOpacity(0.2),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

class EndSessionButton extends StatelessWidget {
  final VoidCallback onPressed;

  const EndSessionButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.red, width: 2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
          child: const Text(
            "END SESSION", 
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, letterSpacing: 1.2)
          ),
        ),
      ),
    );
  }
}
