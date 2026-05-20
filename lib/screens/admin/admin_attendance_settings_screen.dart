import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/enhanced_attendance_service.dart';

class AdminAttendanceSettingsScreen extends StatefulWidget {
  const AdminAttendanceSettingsScreen({super.key});

  @override
  _AdminAttendanceSettingsScreenState createState() => _AdminAttendanceSettingsScreenState();
}

class _AdminAttendanceSettingsScreenState extends State<AdminAttendanceSettingsScreen> {
  final EnhancedAttendanceService _service = EnhancedAttendanceService();
  bool _isLoading = true;
  Map<String, dynamic> _settings = {};

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    final data = await _service.getSettings();
    setState(() {
      _settings = data;
      _isLoading = false;
    });
  }

  Future<void> _updateSetting(String key, String newVal) async {
    setState(() => _isLoading = true);
    final result = await _service.updateSettings(key, newVal);
    if (result['success'] == true || result['message']?.contains('successfully')) {
      await _loadSettings();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Policy updated")));
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] ?? "Update failed"), backgroundColor: Colors.redAccent));
    }
  }

  Future<void> _toggleSetting(String key, bool currentVal) async {
    final newVal = !currentVal ? "1" : "0";
    await _updateSetting(key, newVal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text("Attendance Policy", style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildSectionHeader("Calculation Rules"),
              _buildToggleTile(
                "Include Exams", 
                "Should Exam attendance count towards the overall percentage?",
                "include_exams_in_percentage",
              ),
              _buildToggleTile(
                "Include Viva", 
                "Should Viva sessions count towards the overall percentage?",
                "include_viva_in_percentage",
              ),
              _buildToggleTile(
                "Include Practicals", 
                "Should Practical sessions count towards the overall percentage?",
                "include_practicals_in_percentage",
              ),
              const SizedBox(height: 32),
              _buildSectionHeader("Live Window Controls"),
              _buildSliderTile(
                "Default Window",
                "Initial time given for new sessions.",
                "attendance_default_duration",
                5, 20, 3
              ),
              _buildSliderTile(
                "Maximum Window",
                "Highest limit a teacher can extend to.",
                "attendance_max_limit",
                10, 30, 4
              ),
              _buildHardCapWarning(),
              const SizedBox(height: 32),
              _buildSectionHeader("System Policies"),
              _buildSliderTile(
                "Attendance Threshold",
                "Minimum required percentage. Students below this will be flagged.",
                "attendance_critical_threshold",
                60, 100, 8
              ),
              _buildSliderTile(
                "Late Marking Weight",
                "How much credit a 'Late' student gets (0% to 100%).",
                "late_marking_weight",
                0, 100, 10
              ),
              _buildInfoTile(
                "Holiday Enforcement", 
                "Strict: Teachers are blocked from marking presence on days designated as Holidays.",
                Icons.lock_clock
              ),
            ],
          ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(title.toUpperCase(), style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.grey, letterSpacing: 1.2)),
    );
  }

  Widget _buildToggleTile(String title, String subtitle, String key) {
    final bool value = _settings[key] == "1";
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
      child: SwitchListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        value: value,
        onChanged: (val) => _toggleSetting(key, value),
        activeColor: Colors.indigo,
      ),
    );
  }

  Widget _buildSliderTile(String title, String subtitle, String key, double min, double max, int divisions) {
    final double value = double.tryParse(_settings[key]?.toString() ?? "15") ?? 15.0;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text("${value.toInt()} min", style: const TextStyle(color: Colors.indigo, fontWeight: FontWeight.bold)),
            ],
          ),
          Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            activeColor: Colors.indigo,
            onChanged: (val) => _updateSetting(key, val.toInt().toString()),
          ),
        ],
      ),
    );
  }

  Widget _buildHardCapWarning() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.red.withOpacity(0.05), borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          const Icon(Icons.security, color: Colors.red, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              "System Hard Cap: No session can exceed 30 minutes to ensure attendance integrity.",
              style: TextStyle(color: Colors.red.shade800, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(String title, String subtitle, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.05), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.indigo.withOpacity(0.1))),
      child: Row(
        children: [
          Icon(icon, color: Colors.indigo),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
                Text(subtitle, style: TextStyle(fontSize: 11, color: Colors.indigo.withOpacity(0.7))),
              ],
            ),
          )
        ],
      ),
    );
  }
}
