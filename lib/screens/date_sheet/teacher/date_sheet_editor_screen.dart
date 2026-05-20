import 'package:flutter/material.dart';
import '../../../models/date_sheet_model.dart';
import '../../../services/date_sheet_service.dart';
import 'package:intl/intl.dart';

class DateSheetEditorScreen extends StatefulWidget {
  final int id;
  const DateSheetEditorScreen({super.key, required this.id});

  @override
  State<DateSheetEditorScreen> createState() => _DateSheetEditorScreenState();
}

class _DateSheetEditorScreenState extends State<DateSheetEditorScreen> {
  final DateSheetService _service = DateSheetService();
  DateSheet? _dateSheet;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final details = await _service.fetchDateSheetDetails(widget.id);
      setState(() {
        _dateSheet = details;
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_dateSheet == null) return const Scaffold(body: Center(child: Text('Failed to load.')));

    return Scaffold(
      appBar: AppBar(
        title: Text('${_dateSheet!.course} - Sem ${_dateSheet!.semester}'),
        backgroundColor: Colors.indigo,
        actions: [
          Switch(
            value: _dateSheet!.published,
            onChanged: (val) async {
              // Immediate UI feedback
              setState(() {
                _dateSheet = DateSheet(
                  id: _dateSheet!.id,
                  classId: _dateSheet!.classId,
                  course: _dateSheet!.course,
                  semester: _dateSheet!.semester,
                  year: _dateSheet!.year,
                  examType: _dateSheet!.examType,
                  published: val,
                  status: val ? 'published' : 'draft',
                  pdfPath: _dateSheet!.pdfPath,
                  creatorName: _dateSheet!.creatorName,
                  createdAt: _dateSheet!.createdAt,
                  entries: _dateSheet!.entries,
                );
              });

              try {
                await _service.togglePublish(widget.id, val);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(val ? 'Date sheet published!' : 'Unpublished (Draft)'),
                  backgroundColor: val ? Colors.green : Colors.orange,
                  duration: const Duration(seconds: 1),
                ));
              } catch (e) {
                // Revert on error
                _loadData();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
              }
            },
            activeColor: Colors.white,
          ),
          const Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: Center(child: Text('Publish', style: TextStyle(fontSize: 12))),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: Column(
          children: [
            _buildHeaderInfo(),
            const Divider(height: 1),
            Expanded(child: _buildEntriesList()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEntryDialog(),
        label: const Text('Add Exam'),
        icon: const Icon(Icons.add),
        backgroundColor: Colors.indigo,
      ),
    );
  }

  Widget _buildHeaderInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.indigo.withOpacity(0.05),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _infoTile('Exam Type', _dateSheet!.examType),
          _infoTile('Year', _dateSheet!.year.toString()),
          _infoTile('Entries', _dateSheet!.entries.length.toString()),
        ],
      ),
    );
  }

  Widget _infoTile(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }

  Widget _buildEntriesList() {
    if (_dateSheet!.entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today, size: 48, color: Colors.grey[300]),
            const SizedBox(height: 8),
            const Text('No exams scheduled yet.'),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: _dateSheet!.entries.length,
      itemBuilder: (context, index) {
        final entry = _dateSheet!.entries[index];
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 2,
          child: ListTile(
            leading: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('MMM').format(DateTime.parse(entry.examDate)),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
                ),
                Text(
                  DateFormat('dd').format(DateTime.parse(entry.examDate)),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            title: Text(entry.subjectName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${entry.startTime} - ${entry.endTime} | Room: ${entry.room}'),
                Text('Teacher: ${entry.teacherName ?? "N/A"}', style: const TextStyle(fontSize: 12)),
                if (entry.status == 'Rescheduled')
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                    color: Colors.red.withOpacity(0.1),
                    child: Text('UPDATED', style: TextStyle(color: Colors.red[700], fontSize: 10, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showEntryDialog(entry: entry)),
                IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _confirmDelete(entry.id)),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showEntryDialog({DateSheetEntry? entry}) {
    final TextEditingController subjectCtrl = TextEditingController(text: entry?.subjectName);
    final TextEditingController teacherCtrl = TextEditingController(text: entry?.teacherId.toString());
    final TextEditingController roomCtrl = TextEditingController(text: entry?.room);
    DateTime selectedDate = entry != null ? DateTime.parse(entry.examDate) : DateTime.now();
    TimeOfDay startTime = entry != null ? _parseTime(entry.startTime) : const TimeOfDay(hour: 10, minute: 0);
    TimeOfDay endTime = entry != null ? _parseTime(entry.endTime) : const TimeOfDay(hour: 13, minute: 0);

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(entry == null ? 'Add Exam Entry' : 'Edit Exam Entry'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: subjectCtrl,
                      decoration: const InputDecoration(labelText: 'Subject Name', hintText: 'Data Structures'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: teacherCtrl,
                      decoration: const InputDecoration(labelText: 'Teacher Record ID', hintText: 'Enter internal ID (e.g. 1)'),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: roomCtrl,
                      decoration: const InputDecoration(labelText: 'Room', hintText: 'Room 101'),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      title: const Text('Exam Date'),
                      subtitle: Text(DateFormat('yyyy-MM-dd').format(selectedDate)),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 365)),
                          lastDate: DateTime.now().add(const Duration(days: 365)),
                        );
                        if (d != null) setDialogState(() => selectedDate = d);
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: ListTile(
                            title: const Text('Start'),
                            subtitle: Text(startTime.format(context)),
                            onTap: () async {
                              final t = await showTimePicker(context: context, initialTime: startTime);
                              if (t != null) setDialogState(() => startTime = t);
                            },
                          ),
                        ),
                        Expanded(
                          child: ListTile(
                            title: const Text('End'),
                            subtitle: Text(endTime.format(context)),
                            onTap: () async {
                              final t = await showTimePicker(context: context, initialTime: endTime);
                              if (t != null) setDialogState(() => endTime = t);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    if (subjectCtrl.text.isEmpty || teacherCtrl.text.isEmpty || roomCtrl.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
                      return;
                    }

                    final newEntry = DateSheetEntry(
                      id: entry?.id ?? 0,
                      dateSheetId: widget.id,
                      subjectName: subjectCtrl.text,
                      teacherId: int.parse(teacherCtrl.text),
                      examDate: DateFormat('yyyy-MM-dd').format(selectedDate),
                      startTime: '${startTime.hour.toString().padLeft(2, '0')}:${startTime.minute.toString().padLeft(2, '0')}',
                      endTime: '${endTime.hour.toString().padLeft(2, '0')}:${endTime.minute.toString().padLeft(2, '0')}',
                      room: roomCtrl.text,
                      status: 'Scheduled',
                    );

                    try {
                      if (entry == null) {
                        final result = await _service.addEntry(newEntry);
                        Navigator.pop(context);
                        if (result['warning'] != null) {
                          _showWarningDialog(result['warning']);
                        }
                      } else {
                        await _service.updateEntry(newEntry);
                        Navigator.pop(context);
                      }
                      _loadData();
                    } catch (e) {
                      String msg = e.toString();
                      if (msg.contains('409') || msg.contains('clash') || msg.contains('booked')) {
                         _showClashError(msg);
                      } else {
                         ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showClashError(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 8),
            Text('Schedule Clash!'),
          ],
        ),
        content: Text(message.replaceAll('Exception:', '')),
        actions: [
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Ok, let me fix it')),
        ],
      ),
    );
  }

  void _showWarningDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.amber[50],
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange),
            SizedBox(width: 8),
            Text('Subject Check'),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Understood')),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(int entryId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Exam?'),
        content: const Text('Are you sure you want to remove this exam from the schedule?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (ok == true) {
      try {
        await _service.deleteEntry(entryId);
        _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  TimeOfDay _parseTime(String time) {
    final parts = time.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }
}
