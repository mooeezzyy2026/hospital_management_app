import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shimmer/shimmer.dart';
import 'main.dart';
import 'direct_messages.dart';

void _showAnimatedSuccess(BuildContext context, String message, {Color color = Colors.green, IconData icon = Icons.check_circle}) {
  showDialog(context: context, barrierDismissible: false, builder: (context) => Dialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), child: Padding(padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: color, size: 90).animate().scale(duration: 500.ms, curve: Curves.easeOutBack), const SizedBox(height: 24), Text(message, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F)))],))));
  Future.delayed(const Duration(milliseconds: 1500), () { if (context.mounted) Navigator.pop(context); });
}

String _formatTimestamp(Timestamp? timestamp) {
  if (timestamp == null) return 'Pending...';
  DateTime dt = timestamp.toDate();
  int h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  String m = dt.minute.toString().padLeft(2, '0');
  String ampm = dt.hour >= 12 ? 'PM' : 'AM';
  return '${dt.day}/${dt.month}/${dt.year} $h:$m $ampm';
}

class NurseMODashboard extends StatefulWidget {
  const NurseMODashboard({super.key});
  @override
  State<NurseMODashboard> createState() => _NurseMODashboardState();
}

class _NurseMODashboardState extends State<NurseMODashboard> {
  int _selectedIndex = 0;
  String _staffName = "Loading...";
  String _staffRole = "Nurse";
  String _staffDept = "General Ward";
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() { super.initState(); _fetchProfile(); }

  Future<void> _fetchProfile() async {
    if (currentUser != null) {
      DocumentSnapshot profile = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (profile.exists && mounted) { setState(() { _staffName = profile['name'] ?? 'Staff'; _staffRole = profile['role'] ?? 'Nurse'; _staffDept = profile['department'] ?? 'General Ward'; }); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      MyTasksTab(staffName: _staffName, currentUser: currentUser),
      LogVitalsTab(staffName: _staffName),
      NursePatientWardTab(staffName: _staffName),
      NurseLogIssueTab(staffName: _staffName, staffDept: _staffDept, currentUser: currentUser),
      const DirectMessagesTab(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)], begin: Alignment.topLeft, end: Alignment.bottomRight))),
        title: Text('Clinical Staff Portal', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white)),
        actions: [IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: () async { HapticFeedback.mediumImpact(); await FirebaseAuth.instance.signOut(); if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen())); })],
      ),
      body: tabs[_selectedIndex],
      bottomNavigationBar: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('direct_messages').where('receiverId', isEqualTo: currentUser?.uid).where('isRead', isEqualTo: false).snapshots(),
          builder: (context, snapshot) {
            int unreadCount = snapshot.hasData ? snapshot.data!.docs.length : 0;
            return Container(
              decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(blurRadius: 20, color: Colors.black.withOpacity(.1))]),
              child: SafeArea(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8),
                    child: GNav(
                      rippleColor: Colors.grey[300]!, hoverColor: Colors.grey[100]!, gap: 4, activeColor: Colors.white, iconSize: 22, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), duration: const Duration(milliseconds: 400), tabBackgroundColor: const Color(0xFF1B3B6F), color: Colors.grey.shade600, textStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                      tabs: [
                        const GButton(icon: Icons.checklist, text: 'Tasks'),
                        const GButton(icon: Icons.monitor_heart, text: 'Vitals'),
                        const GButton(icon: Icons.hotel_outlined, text: 'Ward'),
                        const GButton(icon: Icons.report_problem_outlined, text: 'Issues'),
                        GButton(icon: Icons.chat_bubble_outline, text: 'Messages', leading: unreadCount > 0 ? Badge(backgroundColor: Colors.red, label: Text(unreadCount.toString(), style: const TextStyle(color: Colors.white)), child: Icon(Icons.chat_bubble_outline, color: _selectedIndex == 4 ? Colors.white : Colors.grey.shade600)) : null)
                      ],
                      selectedIndex: _selectedIndex,
                      onTabChange: (index) { HapticFeedback.selectionClick(); setState(() => _selectedIndex = index); },
                    ),
                  ),
                ),
              ),
            );
          }
      ),
    );
  }
}

class MyTasksTab extends StatelessWidget {
  final String staffName;
  final User? currentUser;
  const MyTasksTab({super.key, required this.staffName, required this.currentUser});

  Future<void> _completeTask(BuildContext context, String docId, String patientName, String doctorName) async {
    HapticFeedback.heavyImpact();
    TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'CONFIRM TIME OF COMPLETION');
    if (t == null) return;

    await FirebaseFirestore.instance.collection('assignments').doc(docId).update({'status': 'Completed', 'completedTime': t.format(context), 'completedTimestamp': FieldValue.serverTimestamp()});
    await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Clinical Task Completed', 'details': 'Completed task for $patientName at ${t.format(context)}', 'performedBy': staffName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()});
    if (context.mounted) _showAnimatedSuccess(context, 'Task Marked Complete!');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('support_chats').doc('Hospital Announcements').collection('messages').orderBy('timestamp', descending: true).limit(1).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
              var latestMsg = snapshot.data!.docs.first.data() as Map<String, dynamic>; String text = latestMsg['text'] ?? ''; String sender = latestMsg['senderName'] ?? 'Admin'; String time = latestMsg['manualTime'] ?? '';
              return Container(margin: const EdgeInsets.only(bottom: 24), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]), child: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.shade100, shape: BoxShape.circle), child: Icon(Icons.campaign, color: Colors.red.shade700, size: 28)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('HOSPITAL BROADCAST', style: GoogleFonts.poppins(color: Colors.red.shade800, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)), Text(time, style: GoogleFonts.poppins(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 10))]), const SizedBox(height: 4), Text(text, style: GoogleFonts.poppins(color: Colors.red.shade900, fontSize: 14, fontWeight: FontWeight.w500)), const SizedBox(height: 6), Text('Posted by: $sender', style: GoogleFonts.poppins(color: Colors.red.shade400, fontSize: 11, fontStyle: FontStyle.italic))]))])).animate().fade(duration: 600.ms).slideY(begin: -0.2, end: 0, curve: Curves.easeOutBack);
            },
          ),
          Text('My Active Tasks', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('Swipe right to mark tasks as completed', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('assignments').where('staffId', isEqualTo: currentUser?.uid).where('status', isEqualTo: 'Active').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.check_circle_outline, size: 64, color: Colors.green), const SizedBox(height: 16), Text('You are all caught up!', style: GoogleFonts.poppins(color: Colors.grey.shade600))]));
                final tasks = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    var doc = tasks[index]; var data = doc.data() as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Slidable(
                        startActionPane: ActionPane(motion: const StretchMotion(), children: [SlidableAction(onPressed: (context) => _completeTask(context, doc.id, data['patientName'] ?? 'Unknown', data['doctorName'] ?? 'Doctor'), backgroundColor: Colors.green, foregroundColor: Colors.white, icon: Icons.check, label: 'Done', borderRadius: BorderRadius.circular(16))]),
                        child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.blue.withOpacity(0.3), width: 1.5), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]), child: ListTile(contentPadding: const EdgeInsets.all(16), leading: CircleAvatar(backgroundColor: Colors.blue.withOpacity(0.15), child: const Icon(Icons.assignment, color: Colors.blue)), title: Text('Patient: ${data['patientName']}', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black)), subtitle: Padding(padding: const EdgeInsets.only(top: 8.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(data['instructions'] ?? '', style: GoogleFonts.poppins(color: Colors.black87, fontSize: 13)), const SizedBox(height: 12), Text('Ordered by: Dr. ${data['doctorName']}', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 11, fontStyle: FontStyle.italic))])))),
                      ),
                    ).animate().fade(duration: 400.ms, delay: (50 * index).ms).slideY(begin: 0.1, end: 0);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class LogVitalsTab extends StatefulWidget {
  final String staffName;
  const LogVitalsTab({super.key, required this.staffName});
  @override
  State<LogVitalsTab> createState() => _LogVitalsTabState();
}

class _LogVitalsTabState extends State<LogVitalsTab> {
  String? _selectedPatientId; String? _selectedPatientName; final _bpController = TextEditingController(); final _hrController = TextEditingController(); final _tempController = TextEditingController(); final _timeController = TextEditingController(); bool _isSubmitting = false;

  Future<void> _submitVitals() async {
    if (_selectedPatientId == null || _bpController.text.isEmpty || _hrController.text.isEmpty || _timeController.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please select a patient, fill vitals, and add timestamp.'), backgroundColor: Colors.red)); return; }
    setState(() => _isSubmitting = true);
    try {
      String vitalsString = 'BP: ${_bpController.text}, HR: ${_hrController.text} bpm, Temp: ${_tempController.text} °C';
      await FirebaseFirestore.instance.collection('patients').doc(_selectedPatientId).update({'latestVitals': vitalsString, 'vitalsLogTime': _timeController.text, 'vitalsLastUpdated': FieldValue.serverTimestamp()});
      await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Logged Patient Vitals', 'details': 'Logged vitals for $_selectedPatientName at ${_timeController.text}', 'performedBy': widget.staffName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()});
      if (mounted) { HapticFeedback.heavyImpact(); _showAnimatedSuccess(context, 'Vitals Saved Successfully!'); _bpController.clear(); _hrController.clear(); _tempController.clear(); _timeController.clear(); setState(() { _selectedPatientId = null; _selectedPatientName = null; }); }
    } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isSubmitting = false); }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20), Text('Log Vitals', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Record daily patient metrics', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)), const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('patients').where('status', isEqualTo: 'Active').snapshots(),
                  builder: (context, snapshot) {
                    List<DropdownMenuItem<String>> patientItems = [];
                    if (snapshot.hasData) { for (var doc in snapshot.data!.docs) { patientItems.add(DropdownMenuItem(value: doc.id, child: Text('${doc['name']} (Bed ${doc['bedNumber']})', style: GoogleFonts.poppins(color: Colors.black)))); } }
                    return DropdownButtonFormField<String>(value: _selectedPatientId, hint: Text('1. Select Patient', style: GoogleFonts.poppins(color: Colors.grey)), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.person)), items: patientItems, onChanged: (val) { setState(() { _selectedPatientId = val; _selectedPatientName = snapshot.data!.docs.firstWhere((doc) => doc.id == val)['name']; }); });
                  },
                ),
                const SizedBox(height: 16),
                Row(children: [Expanded(child: TextField(controller: _bpController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'BP (e.g. 120/80)', prefixIcon: const Icon(Icons.monitor_heart), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))), const SizedBox(width: 12), Expanded(child: TextField(controller: _hrController, keyboardType: TextInputType.number, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Heart Rate', prefixIcon: const Icon(Icons.favorite), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))) ]), const SizedBox(height: 16),
                TextField(controller: _tempController, keyboardType: TextInputType.number, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Temperature (°C)', prefixIcon: const Icon(Icons.thermostat), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 16),
                TextField(controller: _timeController, readOnly: true, style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold), decoration: InputDecoration(labelText: "Time of Reading (Mandatory)", prefixIcon: const Icon(Icons.access_time, color: Colors.red), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.red.shade50), onTap: () async { TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'SELECT TIME OF VITALS'); if (t != null) setState(() => _timeController.text = t.format(context)); }), const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: _isSubmitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.save), onPressed: _isSubmitting ? null : _submitVitals, label: Text(_isSubmitting ? 'Saving...' : 'Save Vitals Record', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              ],
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
        ],
      ),
    );
  }
}

class NursePatientWardTab extends StatefulWidget {
  final String staffName;
  const NursePatientWardTab({super.key, required this.staffName});
  @override
  State<NursePatientWardTab> createState() => _NursePatientWardTabState();
}

class _NursePatientWardTabState extends State<NursePatientWardTab> {

  Color _getConditionColor(String condition) { String lower = condition.toLowerCase(); if (lower.contains('critical') || lower.contains('severe')) return Colors.redAccent; if (lower.contains('stable') || lower.contains('good') || lower.contains('discharged')) return Colors.green; if (lower.contains('review') || lower.contains('pending') || lower.contains('observe')) return Colors.orange; return const Color(0xFF1B3B6F); }

  void _showUpdateConditionDialog(String docId, String currentCondition, String patientName) {
    HapticFeedback.lightImpact(); String selectedCondition = currentCondition; TextEditingController timeCtrl = TextEditingController(); final List<String> conditions = ['Stable', 'Under Observation', 'Review Needed', 'Critical']; if (!conditions.contains(selectedCondition)) conditions.add(selectedCondition);
    showDialog(context: context, builder: (context) => StatefulBuilder(builder: (context, setStateDialog) { return AlertDialog(backgroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Text('Update Condition', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontWeight: FontWeight.bold)), content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Patient: $patientName', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.grey.shade700)), const SizedBox(height: 16), DropdownButtonFormField<String>(value: selectedCondition, dropdownColor: Colors.white, decoration: InputDecoration(labelText: 'Current Status', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: Icon(Icons.favorite, color: _getConditionColor(selectedCondition))), items: conditions.map((c) => DropdownMenuItem(value: c, child: Text(c, style: GoogleFonts.poppins(color: Colors.black)))).toList(), onChanged: (val) => setStateDialog(() => selectedCondition = val!)), const SizedBox(height: 16), TextField(controller: timeCtrl, readOnly: true, style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold), decoration: InputDecoration(labelText: "Time Evaluated", prefixIcon: const Icon(Icons.access_time, color: Colors.red), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.red.shade50), onTap: () async { TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'SELECT TIME'); if (t != null) setStateDialog(() => timeCtrl.text = t.format(context)); })]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.bold))), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: () async { if(timeCtrl.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Time is mandatory'))); return; } await FirebaseFirestore.instance.collection('patients').doc(docId).update({'condition': selectedCondition, 'conditionUpdateTime': timeCtrl.text}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Condition Updated', 'details': 'Updated $patientName to $selectedCondition at ${timeCtrl.text}', 'performedBy': widget.staffName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (context.mounted) { Navigator.pop(context); _showAnimatedSuccess(context, 'Condition Updated!'); } }, child: Text('Save Update', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)))]); }));
  }

  Widget _buildSkeletonLoader() { return ListView.builder(itemCount: 4, itemBuilder: (context, index) { return Shimmer.fromColors(baseColor: Colors.grey.shade300, highlightColor: Colors.grey.shade100, child: Container(margin: const EdgeInsets.only(bottom: 16), height: 80, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))); }); }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20), Text('Ward Monitoring', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Tap any patient to update their condition', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)), const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('patients').where('status', isEqualTo: 'Active').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return _buildSkeletonLoader();
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No active patients on the floor.', style: GoogleFonts.poppins(color: Colors.grey.shade500)));
                final patients = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: patients.length,
                  itemBuilder: (context, index) {
                    var doc = patients[index]; var data = doc.data() as Map<String, dynamic>; String condition = data['condition'] ?? 'Stable'; String lastUpdate = data['conditionUpdateTime'] ?? _formatTimestamp(data['vitalsLastUpdated'] as Timestamp?);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Container(
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(12), leading: CircleAvatar(backgroundColor: Colors.primaries[(data['name'] ?? 'A').length % Colors.primaries.length].withOpacity(0.2), child: Text((data['name'] ?? 'U').substring(0, 1).toUpperCase(), style: GoogleFonts.poppins(color: Colors.primaries[(data['name'] ?? 'A').length % Colors.primaries.length], fontWeight: FontWeight.bold, fontSize: 18))),
                          title: Text(data['name'] ?? 'Unknown Patient', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black)),
                          subtitle: Padding(padding: const EdgeInsets.only(top: 8.0), child: Row(children: [Text('Bed: ${data['bedNumber'] ?? 'N/A'}  •  ', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 13)), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: _getConditionColor(condition).withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: _getConditionColor(condition).withOpacity(0.5))), child: Text(condition, style: GoogleFonts.poppins(color: _getConditionColor(condition), fontSize: 12, fontWeight: FontWeight.w600)))])),
                          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.edit_note, size: 24, color: Colors.blueGrey), const SizedBox(height:4), Text(lastUpdate.split(' ').last, style: GoogleFonts.poppins(fontSize: 9))]),
                          onTap: () => _showUpdateConditionDialog(doc.id, condition, data['name'] ?? 'Patient'),
                        ),
                      ),
                    ).animate().fade(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.1, end: 0);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class NurseLogIssueTab extends StatefulWidget {
  final String staffName;
  final String staffDept;
  final User? currentUser;
  const NurseLogIssueTab({super.key, required this.staffName, required this.staffDept, required this.currentUser});
  @override
  State<NurseLogIssueTab> createState() => _NurseLogIssueTabState();
}

class _NurseLogIssueTabState extends State<NurseLogIssueTab> {
  final _titleController = TextEditingController(); final _descController = TextEditingController(); final _timeController = TextEditingController(); bool _isSubmitting = false;

  Color _getStatusColor(String status) { if (status == 'Resolved') return Colors.green; if (status == 'In Progress') return Colors.blue; return Colors.orange; }
  IconData _getStatusIcon(String status) { if (status == 'Resolved') return Icons.check_circle; if (status == 'In Progress') return Icons.engineering; return Icons.warning_amber_rounded; }

  Future<void> _submitComplaint() async {
    if (_titleController.text.isEmpty || _descController.text.isEmpty || _timeController.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields and timestamp.'), backgroundColor: Colors.red)); return; }
    setState(() => _isSubmitting = true);
    try {
      await FirebaseFirestore.instance.collection('complaints').add({'title': _titleController.text.trim(), 'description': _descController.text.trim(), 'submittedBy': widget.staffName, 'submittedById': widget.currentUser!.uid, 'department': widget.staffDept, 'status': 'Pending', 'manualTimeLogged': _timeController.text, 'timestamp': FieldValue.serverTimestamp()});
      await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Issue Reported', 'details': 'Logged ticket at ${_timeController.text}', 'performedBy': widget.staffName, 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
      if (mounted) { HapticFeedback.heavyImpact(); _titleController.clear(); _descController.clear(); _timeController.clear(); _showAnimatedSuccess(context, 'Maintenance Notified!'); }
    } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isSubmitting = false); }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20), Text('Log Facility Issue', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Alert Maintenance to spills, broken equipment, etc.', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)), const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))]),
            child: Column(
              children: [
                TextField(controller: _titleController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Brief Title (e.g. IV Pump Broken)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 16),
                TextField(controller: _descController, maxLines: 4, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Detailed Description & Location', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), alignLabelWithHint: true)), const SizedBox(height: 16),
                TextField(controller: _timeController, readOnly: true, style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold), decoration: InputDecoration(labelText: "Time Discovered (Mandatory)", prefixIcon: const Icon(Icons.access_time, color: Colors.red), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.red.shade50), onTap: () async { TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'TIME DISCOVERED'); if (t != null) setState(() => _timeController.text = t.format(context)); }), const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: _isSubmitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.build), onPressed: _isSubmitting ? null : _submitComplaint, label: Text(_isSubmitting ? 'Sending Alert...' : 'Notify Maintenance', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              ],
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
          const SizedBox(height: 32), Text('My Logged Tickets', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), const SizedBox(height: 12),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('complaints').where('submittedById', isEqualTo: widget.currentUser?.uid).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(20), child: Text('You have no past maintenance tickets.', style: GoogleFonts.poppins(color: Colors.grey))));
              var tickets = snapshot.data!.docs.toList();
              tickets.sort((a, b) { var dataA = a.data() as Map<String, dynamic>; var dataB = b.data() as Map<String, dynamic>; String statusA = dataA['status']?.toString() ?? 'Pending'; String statusB = dataB['status']?.toString() ?? 'Pending'; int getRank(String s) { if (s == 'Pending') return 1; if (s == 'In Progress') return 2; return 3; } int rankCompare = getRank(statusA).compareTo(getRank(statusB)); if (rankCompare != 0) return rankCompare; Timestamp? tA = dataA['timestamp'] is Timestamp ? dataA['timestamp'] : null; Timestamp? tB = dataB['timestamp'] is Timestamp ? dataB['timestamp'] : null; if (tA == null && tB == null) return 0; if (tA == null) return -1; if (tB == null) return 1; return tB.compareTo(tA); });
              return ListView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: tickets.length,
                itemBuilder: (context, index) {
                  var data = tickets[index].data() as Map<String, dynamic>; String status = data['status'] ?? 'Pending'; String title = data['title'] ?? 'Issue'; Color statusColor = _getStatusColor(status); String logTime = data['manualTimeLogged'] ?? _formatTimestamp(data['timestamp'] as Timestamp?);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: statusColor.withOpacity(0.3), width: 1.5)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(16), leading: CircleAvatar(backgroundColor: statusColor.withOpacity(0.15), child: Icon(_getStatusIcon(status), color: statusColor)),
                      title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)),
                      subtitle: Padding(padding: const EdgeInsets.only(top: 8.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(data['description'] ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 13)), const SizedBox(height:4), Text('Logged: $logTime', style: GoogleFonts.poppins(color: Colors.black87, fontSize: 10, fontWeight: FontWeight.bold))])),
                      trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Text(status, style: GoogleFonts.poppins(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold))),
                    ),
                  ).animate().fade(duration: 400.ms, delay: (50 * index).ms).slideY(begin: 0.1, end: 0);
                },
              );
            },
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}