import 'package:flutter/material.dart';

class TimetableFilters extends StatelessWidget {
  final String selectedDay;
  final String selectedSubject;
  final List<String> days;
  final List<String> subjects;
  final ValueChanged<String?> onDayChanged;
  final ValueChanged<String?> onSubjectChanged;

  const TimetableFilters({
    super.key,
    required this.selectedDay,
    required this.selectedSubject,
    required this.days,
    required this.subjects,
    required this.onDayChanged,
    required this.onSubjectChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _buildDropdown(
          title: 'Day',
          value: selectedDay,
          options: days,
          icon: Icons.calendar_today_outlined,
          onChanged: onDayChanged,
        ),
        _buildDropdown(
          title: 'Subject',
          value: selectedSubject,
          options: subjects,
          icon: Icons.book_outlined,
          onChanged: onSubjectChanged,
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String title,
    required String value,
    required List<String> options,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 160, maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD9E4FF)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          borderRadius: BorderRadius.circular(16),
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          isExpanded: true,
          items: options
              .map(
                (option) => DropdownMenuItem<String>(
                  value: option,
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: const Color(0xFF4461F2)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$title: $option',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
