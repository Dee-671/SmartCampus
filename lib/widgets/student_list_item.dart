import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StudentListItem extends StatefulWidget {
  final String name;
  final String rollNumber;
  final String? status; // "Present", "Absent", or null
  final double? marks;
  final double? totalMarks;
  final ValueChanged<String>? onStatusChanged;
  final ValueChanged<String>? onMarksChanged;
  final bool isAttendanceMode;
  final bool isMarksMode;

  const StudentListItem({
    super.key,
    required this.name,
    required this.rollNumber,
    this.status,
    this.marks,
    this.totalMarks,
    this.onStatusChanged,
    this.onMarksChanged,
    this.isAttendanceMode = false,
    this.isMarksMode = false,
  });

  @override
  State<StudentListItem> createState() => _StudentListItemState();
}

class _StudentListItemState extends State<StudentListItem> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.marks != null
          ? (widget.marks! % 1 == 0
              ? widget.marks!.toInt().toString()
              : widget.marks!.toString())
          : "",
    );
  }

  @override
  void didUpdateWidget(StudentListItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.marks != oldWidget.marks) {
      final newText = widget.marks != null
          ? (widget.marks! % 1 == 0
              ? widget.marks!.toInt().toString()
              : widget.marks!.toString())
          : "";
      if (_controller.text != newText) {
        _controller.text = newText;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: Colors.indigo.shade100,
            radius: 20,
            child: Text(
              widget.name.isNotEmpty ? widget.name[0] : '?',
              style: GoogleFonts.inter(
                color: Colors.indigo,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.name,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                Text(
                  widget.rollNumber,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
          if (widget.isAttendanceMode) _buildAttendanceToggles(),
          if (widget.isMarksMode) _buildMarksInput(),
        ],
      ),
    );
  }

  Widget _buildAttendanceToggles() {
    return Row(
      children: [
        _statusButton("Present", Colors.green, widget.status == "Present"),
        const SizedBox(width: 8),
        _statusButton("Absent", Colors.red, widget.status == "Absent"),
      ],
    );
  }

  Widget _statusButton(String label, Color color, bool isSelected) {
    return GestureDetector(
      onTap: () => widget.onStatusChanged?.call(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? color : color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : color.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: isSelected ? Colors.white : color,
          ),
        ),
      ),
    );
  }

  Widget _buildMarksInput() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 60,
          height: 40,
          child: TextField(
            controller: _controller,
            onChanged: widget.onMarksChanged,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.indigo),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.zero,
              hintText: "00",
              filled: true,
              fillColor: Colors.indigo.withOpacity(0.05),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: Colors.indigo.withOpacity(0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Colors.indigo, width: 2),
              ),
            ),
          ),
        ),
        if (widget.totalMarks != null)
          Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: Text(
              "/ ${widget.totalMarks!.toInt()}",
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black54,
              ),
            ),
          ),
      ],
    );
  }
}
