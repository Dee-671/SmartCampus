import 'package:flutter/material.dart';

import '../models/timetable_model.dart';

class TimetableGrid extends StatelessWidget {
  final List<String> days;
  final List<String> timeSlots;
  final Map<String, TimetableEntry> entriesByKey;
  final String currentDay;
  final String currentSlot;

  const TimetableGrid({
    super.key,
    required this.days,
    required this.timeSlots,
    required this.entriesByKey,
    required this.currentDay,
    required this.currentSlot,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double dayColumnWidth = constraints.maxWidth > 900 ? 170 : 140;
        final double cellWidth = constraints.maxWidth > 900 ? 170 : 150;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                border: TableBorder.symmetric(
                  inside: BorderSide(color: Colors.grey.shade200),
                ),
                columnWidths: {
                  0: FixedColumnWidth(dayColumnWidth),
                  for (int i = 0; i < timeSlots.length; i++) i + 1: FixedColumnWidth(cellWidth),
                },
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFEDF3FF)),
                    children: [
                      _headerCell('Day / Time'),
                      ...timeSlots.map(_headerCell),
                    ],
                  ),
                  ...days.map(
                    (day) => TableRow(
                      children: [
                        _dayCell(day, isCurrentDay: day == currentDay),
                        ...timeSlots.map(
                          (slot) => _classCell(
                            entriesByKey['$day|$slot'],
                            isCurrentClass: day == currentDay && slot == currentSlot,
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
      },
    );
  }

  Widget _headerCell(String title) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: Color(0xFF22336A),
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _dayCell(String day, {required bool isCurrentDay}) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: isCurrentDay ? const Color(0xFFDCE7FF) : const Color(0xFFF8FAFF),
      child: Text(
        day,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: isCurrentDay ? const Color(0xFF2645D8) : const Color(0xFF344054),
        ),
      ),
    );
  }

  Widget _classCell(
    TimetableEntry? entry, {
    required bool isCurrentClass,
  }) {
    if (entry == null) {
      return Container(
        height: 118,
        padding: const EdgeInsets.all(14),
        color: isCurrentClass ? const Color(0xFFF9FAFB) : Colors.white,
        child: Center(
          child: Text(
            'Free',
            style: TextStyle(
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }

    final Color accent = _subjectColor(entry.subject);
    return Container(
      height: 118,
      padding: const EdgeInsets.all(10),
      color: isCurrentClass ? accent.withOpacity(0.15) : Colors.white,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              accent.withOpacity(0.95),
              accent.withOpacity(isCurrentClass ? 0.72 : 0.82),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          border: isCurrentClass
              ? Border.all(color: accent.withOpacity(0.55), width: 2)
              : null,
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(0.16),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isCurrentClass)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'ONGOING',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
            Text(
              entry.subject,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              entry.teacher,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withOpacity(0.95),
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            Text(
              'Room ${entry.room}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.92),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _subjectColor(String subject) {
    const List<Color> palette = [
      Color(0xFF3563E9),
      Color(0xFF00A76F),
      Color(0xFFF59E0B),
      Color(0xFFEF4444),
      Color(0xFF8B5CF6),
      Color(0xFF0EA5E9),
      Color(0xFFEC4899),
      Color(0xFF14B8A6),
    ];

    final int hash = subject.trim().toLowerCase().hashCode;
    return palette[hash.abs() % palette.length];
  }
}
