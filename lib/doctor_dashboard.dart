import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:shimmer/shimmer.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'main.dart';
import 'direct_messages.dart';

void _showAnimatedSuccess(BuildContext context, String message, {Color color = Colors.green, IconData icon = Icons.check_circle}) {
  showDialog(context: context, barrierDismissible: false, builder: (context) => Dialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), child: Padding(padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: color, size: 90).animate().scale(duration: 500.ms, curve: Curves.easeOutBack), const SizedBox(height: 24), Text(message, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F)))],))));
  Future.delayed(const Duration(seconds: 2), () { if (context.mounted) Navigator.pop(context); });
}

class DoctorDashboard extends StatefulWidget {
  const DoctorDashboard({super.key});
  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  int _selectedIndex = 0;
  String _doctorName = "Loading...";
  String _doctorDept = "";
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() { super.initState(); _fetchDoctorProfile(); }

  Future<void> _fetchDoctorProfile() async {
    if (currentUser != null) {
      DocumentSnapshot profile = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (profile.exists && mounted) { setState(() { _doctorName = profile['name'] ?? 'Doctor'; _doctorDept = profile['department'] ?? 'General'; }); }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      PatientWorkspaceTab(doctorName: _doctorName, doctorDept: _doctorDept, currentUser: currentUser),
      DelegatePatientsTab(doctorName: _doctorName, currentUser: currentUser),
      const DirectMessagesTab(),
      LogIssueTab(doctorName: _doctorName, doctorDept: _doctorDept, currentUser: currentUser),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)], begin: Alignment.topLeft, end: Alignment.bottomRight))),
        title: Text('Staff Portal', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white)),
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
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 8),
                  child: GNav(
                    rippleColor: Colors.grey[300]!, hoverColor: Colors.grey[100]!, gap: 8, activeColor: Colors.white, iconSize: 24, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), duration: const Duration(milliseconds: 400), tabBackgroundColor: const Color(0xFF1B3B6F), color: Colors.grey.shade600, textStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
                    tabs: [
                      const GButton(icon: Icons.medical_services_outlined, text: 'Workspace'), const GButton(icon: Icons.assignment_ind_outlined, text: 'Delegate'),
                      GButton(icon: Icons.chat_bubble_outline, text: 'Messages', leading: unreadCount > 0 ? Badge(backgroundColor: Colors.red, label: Text(unreadCount.toString(), style: const TextStyle(color: Colors.white)), child: Icon(Icons.chat_bubble_outline, color: _selectedIndex == 2 ? Colors.white : Colors.grey.shade600)) : null),
                      const GButton(icon: Icons.handyman_outlined, text: 'Maintenance'),
                    ],
                    selectedIndex: _selectedIndex,
                    onTabChange: (index) { HapticFeedback.selectionClick(); setState(() => _selectedIndex = index); },
                  ),
                ),
              ),
            );
          }
      ),
    );
  }
}

class PatientWorkspaceTab extends StatefulWidget {
  final String doctorName;
  final String doctorDept;
  final User? currentUser;

  const PatientWorkspaceTab({super.key, required this.doctorName, required this.doctorDept, required this.currentUser});
  @override
  State<PatientWorkspaceTab> createState() => _PatientWorkspaceTabState();
}

class _PatientWorkspaceTabState extends State<PatientWorkspaceTab> {
  final _patientNameController = TextEditingController(); final _patientBedController = TextEditingController(); final _patientConditionController = TextEditingController(); bool _isAddingPatient = false;

  Color _getConditionColor(String condition) { String lower = condition.toLowerCase(); if (lower.contains('critical') || lower.contains('severe')) return Colors.redAccent; if (lower.contains('stable') || lower.contains('good')) return Colors.green; if (lower.contains('review') || lower.contains('pending') || lower.contains('observe')) return Colors.orange; return const Color(0xFF1B3B6F); }

  Future<void> _addNewPatient() async {
    if (_patientNameController.text.isEmpty || _patientBedController.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name and Bed Number are required!'), backgroundColor: Colors.red)); return; }
    setState(() => _isAddingPatient = true);
    try { await FirebaseFirestore.instance.collection('patients').add({'name': _patientNameController.text.trim(), 'bedNumber': _patientBedController.text.trim(), 'condition': _patientConditionController.text.trim().isEmpty ? 'Stable' : _patientConditionController.text.trim(), 'assignedDoctorId': widget.currentUser!.uid, 'department': widget.doctorDept, 'status': 'Active', 'admittedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Admitted New Patient', 'details': 'Admitted ${_patientNameController.text.trim()} to Bed ${_patientBedController.text.trim()}', 'performedBy': widget.doctorName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (mounted) { Navigator.pop(context); HapticFeedback.heavyImpact(); _showAnimatedSuccess(context, 'Patient Admitted Successfully!'); _patientNameController.clear(); _patientBedController.clear(); _patientConditionController.clear(); } } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isAddingPatient = false); }
  }

  Future<void> _dischargePatient(String docId, String patientName) async {
    HapticFeedback.heavyImpact(); await FirebaseFirestore.instance.collection('patients').doc(docId).update({'status': 'Discharged', 'bedNumber': '', 'dischargedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Patient Discharged', 'details': 'Officially discharged $patientName from the ward.', 'performedBy': widget.doctorName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (mounted) { _showAnimatedSuccess(context, '$patientName Discharged!'); }
  }

  void _showAddPatientDialog() {
    HapticFeedback.lightImpact();
    showDialog(context: context, barrierDismissible: false, builder: (context) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Text('Admit New Patient', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontWeight: FontWeight.bold)), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: _patientNameController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Patient Full Name', prefixIcon: const Icon(Icons.person), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 12), TextField(controller: _patientBedController, keyboardType: TextInputType.number, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Bed Number', prefixIcon: const Icon(Icons.bed), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 12), TextField(controller: _patientConditionController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Condition (e.g., Stable, Critical)', prefixIcon: const Icon(Icons.favorite), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))])), actions: [TextButton(onPressed: () { _patientNameController.clear(); _patientBedController.clear(); _patientConditionController.clear(); Navigator.pop(context); }, child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey))), ElevatedButton(onPressed: _isAddingPatient ? null : _addNewPatient, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: _isAddingPatient ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text('Save Patient', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)))]));
  }

  Widget _buildSkeletonLoader() { return ListView.builder(itemCount: 4, itemBuilder: (context, index) { return Shimmer.fromColors(baseColor: Colors.grey.shade300, highlightColor: Colors.grey.shade100, child: Container(margin: const EdgeInsets.only(bottom: 16), height: 80, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)))); }); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, floatingActionButton: FloatingActionButton.extended(onPressed: _showAddPatientDialog, backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, icon: const Icon(Icons.person_add), label: Text('Add Patient', style: GoogleFonts.poppins(fontWeight: FontWeight.w600))),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('support_chats').doc('Hospital Announcements').collection('messages').orderBy('timestamp', descending: true).limit(1).snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
                var latestMsg = snapshot.data!.docs.first.data() as Map<String, dynamic>; String text = latestMsg['text'] ?? ''; String sender = latestMsg['senderName'] ?? 'HOD'; String time = latestMsg['manualTime'] ?? '';
                return Container(margin: const EdgeInsets.only(bottom: 24), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]), child: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.shade100, shape: BoxShape.circle), child: Icon(Icons.campaign, color: Colors.red.shade700, size: 28)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('HOSPITAL BROADCAST', style: GoogleFonts.poppins(color: Colors.red.shade800, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)), Text(time, style: GoogleFonts.poppins(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 10))]), const SizedBox(height: 4), Text(text, style: GoogleFonts.poppins(color: Colors.red.shade900, fontSize: 14, fontWeight: FontWeight.w500)), const SizedBox(height: 6), Text('Posted by: $sender', style: GoogleFonts.poppins(color: Colors.red.shade400, fontSize: 11, fontStyle: FontStyle.italic))]))])).animate().fade(duration: 600.ms).slideY(begin: -0.2, end: 0, curve: Curves.easeOutBack);
              },
            ),

            Text('Welcome, ${widget.doctorName}', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('${widget.doctorDept} Department', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)), const SizedBox(height: 30),
            Text('My Assigned Patients', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('patients').where('assignedDoctorId', isEqualTo: widget.currentUser?.uid).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return _buildSkeletonLoader();
                  var activePatients = []; if (snapshot.hasData) { activePatients = snapshot.data!.docs.where((doc) { var data = doc.data() as Map<String, dynamic>; return data['status'] != 'Discharged'; }).toList(); }
                  if (activePatients.isEmpty) { return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.person_off, size: 64, color: Colors.grey.shade300), const SizedBox(height: 16), Text('You have no active patients.', style: GoogleFonts.poppins(color: Colors.grey.shade500))])); }

                  return ListView.builder(
                    itemCount: activePatients.length,
                    itemBuilder: (context, index) {
                      var doc = activePatients[index]; var patientData = doc.data() as Map<String, dynamic>;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Slidable(
                          startActionPane: ActionPane(motion: const StretchMotion(), children: [SlidableAction(onPressed: (context) => _dischargePatient(doc.id, patientData['name'] ?? 'Unknown'), backgroundColor: Colors.teal, foregroundColor: Colors.white, icon: Icons.exit_to_app, label: 'Discharge', borderRadius: BorderRadius.circular(16))]),
                          endActionPane: ActionPane(motion: const ScrollMotion(), children: [SlidableAction(onPressed: (context) { HapticFeedback.lightImpact(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Medical records locked pending approval.'))); }, backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, icon: Icons.folder_shared, label: 'Records', borderRadius: BorderRadius.circular(16))]),
                          child: Container(
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12), leading: CircleAvatar(radius: 24, backgroundColor: Colors.primaries[(patientData['name'] ?? 'A').length % Colors.primaries.length].withOpacity(0.2), child: Text((patientData['name'] ?? 'U').substring(0, 1).toUpperCase(), style: GoogleFonts.poppins(color: Colors.primaries[(patientData['name'] ?? 'A').length % Colors.primaries.length], fontWeight: FontWeight.bold, fontSize: 18))),
                              title: Text(patientData['name'] ?? 'Unknown Patient', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
                              subtitle: Padding(padding: const EdgeInsets.only(top: 8.0), child: Row(children: [Text('Bed: ${patientData['bedNumber'] ?? 'N/A'}  •  ', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 13)), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: _getConditionColor(patientData['condition'] ?? '').withOpacity(0.1), borderRadius: BorderRadius.circular(8), border: Border.all(color: _getConditionColor(patientData['condition'] ?? '').withOpacity(0.5))), child: Text(patientData['condition'] ?? 'Stable', style: GoogleFonts.poppins(color: _getConditionColor(patientData['condition'] ?? ''), fontSize: 12, fontWeight: FontWeight.w600)))])),
                              trailing: const Icon(Icons.swipe, size: 20, color: Colors.grey),
                            ),
                          ),
                        ),
                      ).animate().fade(duration: 500.ms, delay: (50 * index).ms).slideX(begin: 0.2, end: 0, curve: Curves.easeOutQuad);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DelegatePatientsTab extends StatefulWidget {
  final String doctorName;
  final User? currentUser;
  const DelegatePatientsTab({super.key, required this.doctorName, required this.currentUser});
  @override
  State<DelegatePatientsTab> createState() => _DelegatePatientsTabState();
}

class _DelegatePatientsTabState extends State<DelegatePatientsTab> {
  String? _selectedPatientId; String? _selectedPatientName; String? _selectedTargetRole; String? _selectedStaffId; String? _selectedStaffName; final _instructionsController = TextEditingController(); bool _isAssigning = false;

  Future<void> _assignPatient() async {
    if (_selectedPatientId == null || _selectedStaffId == null || _instructionsController.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please complete all fields.'), backgroundColor: Colors.red)); return; }
    setState(() => _isAssigning = true);
    try { await FirebaseFirestore.instance.collection('assignments').add({'doctorId': widget.currentUser!.uid, 'doctorName': widget.doctorName, 'patientId': _selectedPatientId, 'patientName': _selectedPatientName, 'staffId': _selectedStaffId, 'staffName': _selectedStaffName, 'staffRole': _selectedTargetRole, 'instructions': _instructionsController.text.trim(), 'status': 'Active', 'assignedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Delegated Task', 'details': 'Assigned $_selectedPatientName to $_selectedStaffName ($_selectedTargetRole)', 'performedBy': widget.doctorName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (mounted) { HapticFeedback.heavyImpact(); _showAnimatedSuccess(context, 'Task Delegated Successfully!'); setState(() { _selectedPatientId = null; _selectedPatientName = null; _selectedTargetRole = null; _selectedStaffId = null; _selectedStaffName = null; _instructionsController.clear(); }); } } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isAssigning = false); }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20), Text('Delegate Tasks', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Assign your patients to MOs or Nurses', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)), const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('patients').where('assignedDoctorId', isEqualTo: widget.currentUser?.uid).snapshots(),
                  builder: (context, snapshot) {
                    List<DropdownMenuItem<String>> patientItems = [];
                    if (snapshot.hasData) { var activePatients = snapshot.data!.docs.where((doc) => (doc.data() as Map)['status'] != 'Discharged').toList(); for (var doc in activePatients) { patientItems.add(DropdownMenuItem(value: doc.id, child: Text(doc['name'] ?? 'Unknown', style: GoogleFonts.poppins(color: Colors.black)))); } }
                    return DropdownButtonFormField<String>(value: _selectedPatientId, hint: Text('1. Select Your Patient', style: GoogleFonts.poppins(color: Colors.grey)), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.person)), items: patientItems, onChanged: (val) { setState(() { _selectedPatientId = val; _selectedPatientName = snapshot.data!.docs.firstWhere((doc) => doc.id == val)['name']; }); });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(value: _selectedTargetRole, hint: Text('2. Select Staff Role', style: GoogleFonts.poppins(color: Colors.grey)), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.work_outline)), items: [DropdownMenuItem(value: 'Medical Officer', child: Text('Medical Officer (MO)', style: GoogleFonts.poppins(color: Colors.black))), DropdownMenuItem(value: 'Nurse', child: Text('Nurse', style: GoogleFonts.poppins(color: Colors.black)))], onChanged: (val) { setState(() { _selectedTargetRole = val; _selectedStaffId = null; _selectedStaffName = null; }); }),
                const SizedBox(height: 16),
                if (_selectedTargetRole != null) ...[
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('staff').where('role', isEqualTo: _selectedTargetRole).snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      List<DropdownMenuItem<String>> staffItems = [];
                      if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) { for (var doc in snapshot.data!.docs) { staffItems.add(DropdownMenuItem(value: doc.id, child: Text(doc['name'] ?? 'Unknown', style: GoogleFonts.poppins(color: Colors.black)))); } } else { return Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text('No staff found for this role.', style: GoogleFonts.poppins(color: Colors.red))); }
                      return DropdownButtonFormField<String>(value: _selectedStaffId, hint: Text('3. Select $_selectedTargetRole', style: GoogleFonts.poppins(color: Colors.grey)), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.badge)), items: staffItems, onChanged: (val) { setState(() { _selectedStaffId = val; _selectedStaffName = snapshot.data!.docs.firstWhere((doc) => doc.id == val)['name']; }); });
                    },
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(controller: _instructionsController, maxLines: 3, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: '4. Task / Instructions', labelStyle: GoogleFonts.poppins(), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: _isAssigning ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.send), onPressed: _isAssigning ? null : _assignPatient, label: Text(_isAssigning ? 'Assigning...' : 'Assign Patient to Staff', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              ],
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
        ],
      ),
    );
  }
}

class LogIssueTab extends StatefulWidget {
  final String doctorName;
  final String doctorDept;
  final User? currentUser;

  const LogIssueTab({super.key, required this.doctorName, required this.doctorDept, required this.currentUser});
  @override
  State<LogIssueTab> createState() => _LogIssueTabState();
}

class _LogIssueTabState extends State<LogIssueTab> {
  final _titleController = TextEditingController(); final _descController = TextEditingController(); final _timeController = TextEditingController(); bool _isSubmitting = false;

  Color _getStatusColor(String status) { if (status == 'Resolved') return Colors.green; if (status == 'In Progress') return Colors.blue; return Colors.orange; }
  IconData _getStatusIcon(String status) { if (status == 'Resolved') return Icons.check_circle; if (status == 'In Progress') return Icons.engineering; return Icons.warning_amber_rounded; }

  Future<void> _submitComplaint() async {
    if (_titleController.text.isEmpty || _descController.text.isEmpty || _timeController.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill out all fields and timestamp'), backgroundColor: Colors.red)); return; }
    setState(() => _isSubmitting = true);
    try {
      await FirebaseFirestore.instance.collection('complaints').add({'title': _titleController.text.trim(), 'description': _descController.text.trim(), 'submittedBy': widget.doctorName, 'submittedById': widget.currentUser!.uid, 'department': widget.doctorDept, 'status': 'Pending', 'manualTimeLogged': _timeController.text, 'timestamp': FieldValue.serverTimestamp()});
      await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Issue Reported', 'details': 'Logged ticket: ${_titleController.text.trim()}', 'performedBy': widget.doctorName, 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
      if (mounted) { HapticFeedback.heavyImpact(); _showAnimatedSuccess(context, 'Ticket Sent to Maintenance'); _titleController.clear(); _descController.clear(); _timeController.clear(); }
    } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isSubmitting = false); }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20), Text('Facility Maintenance', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Tickets go directly to the Facility Manager', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)), const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))]),
            child: Column(
              children: [
                TextField(controller: _titleController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Brief Title (e.g. Broken Light in ER)', labelStyle: GoogleFonts.poppins(color: Colors.grey), prefixIcon: const Icon(Icons.title), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 16),
                TextField(controller: _descController, maxLines: 4, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Detailed Description', labelStyle: GoogleFonts.poppins(color: Colors.grey), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), alignLabelWithHint: true)), const SizedBox(height: 16),
                TextField(controller: _timeController, readOnly: true, style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold), decoration: InputDecoration(labelText: "Time Discovered (Mandatory)", prefixIcon: const Icon(Icons.access_time, color: Colors.red), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.red.shade50), onTap: () async { TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'TIME DISCOVERED'); if (t != null) setState(() => _timeController.text = t.format(context)); }), const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: _isSubmitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.send), onPressed: _isSubmitting ? null : _submitComplaint, label: Text(_isSubmitting ? 'Sending Ticket...' : 'Submit Official Ticket', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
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
              tickets.sort((a, b) { String statusA = (a.data() as Map<String, dynamic>)['status'] ?? ''; String statusB = (b.data() as Map<String, dynamic>)['status'] ?? ''; int getRank(String s) { if (s == 'Pending') return 1; if (s == 'In Progress') return 2; return 3; } return getRank(statusA).compareTo(getRank(statusB)); });

              return ListView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: tickets.length,
                itemBuilder: (context, index) {
                  var data = tickets[index].data() as Map<String, dynamic>; String status = data['status'] ?? 'Pending'; String title = data['title'] ?? 'Issue'; Color statusColor = _getStatusColor(status);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: statusColor.withOpacity(0.3), width: 1.5)),
                    child: ListTile(contentPadding: const EdgeInsets.all(16), leading: CircleAvatar(backgroundColor: statusColor.withOpacity(0.15), child: Icon(_getStatusIcon(status), color: statusColor)), title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87)), subtitle: Padding(padding: const EdgeInsets.only(top: 8.0), child: Text(data['description'] ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 13))), trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Text(status, style: GoogleFonts.poppins(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold)))),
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