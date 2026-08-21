import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'main.dart';
import 'direct_messages.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';



void _showAnimatedSuccess(BuildContext context, String message, {Color color = Colors.green, IconData icon = Icons.check_circle}) {
  showDialog(context: context, barrierDismissible: false, builder: (context) => Dialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)), child: Padding(padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: color, size: 90).animate().scale(duration: 500.ms, curve: Curves.easeOutBack), const SizedBox(height: 24), Text(message, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F)))],))));
  Future.delayed(const Duration(seconds: 2), () { if (context.mounted) Navigator.pop(context); });
}

String _formatTimestamp(Timestamp? timestamp) {
  if (timestamp == null) return 'Time Pending...';
  DateTime dt = timestamp.toDate();
  int h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  String m = dt.minute.toString().padLeft(2, '0');
  String ampm = dt.hour >= 12 ? 'PM' : 'AM';
  return '${dt.day}/${dt.month}/${dt.year} at $h:$m $ampm';
}

class ITAdminDashboard extends StatefulWidget {
  const ITAdminDashboard({super.key});
  @override
  State<ITAdminDashboard> createState() => _ITAdminDashboardState();
}

class _ITAdminDashboardState extends State<ITAdminDashboard> {
  int _selectedIndex = 0;
  String _staffName = "Loading...";
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() { super.initState(); _fetchProfile(); }

  Future<void> _fetchProfile() async {
    if (currentUser != null) {
      DocumentSnapshot profile = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (profile.exists && mounted) setState(() => _staffName = profile['name'] ?? 'IT Admin');
    }
  }

  void _showPostBroadcastDialog() {
    HapticFeedback.lightImpact();
    final _msgCtrl = TextEditingController();
    final _timeCtrl = TextEditingController();
    bool _isSending = false;

    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
            builder: (context, setStateDialog) => AlertDialog(
                backgroundColor: Colors.white, surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: Row(children: [Icon(Icons.campaign, color: Colors.red.shade700), const SizedBox(width: 8), Text('New Broadcast', style: GoogleFonts.poppins(color: Colors.red.shade700, fontWeight: FontWeight.bold))]),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _timeCtrl, readOnly: true, style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(labelText: "Confirm Time (Mandatory)", labelStyle: GoogleFonts.poppins(color: Colors.red.shade700), prefixIcon: const Icon(Icons.access_time, color: Colors.red), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.red.shade50),
                      onTap: () async {
                        TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'TIME OF BROADCAST');
                        if (t != null) setStateDialog(() => _timeCtrl.text = t.format(context));
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(controller: _msgCtrl, maxLines: 4, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: "Write hospital-wide announcement...", labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), alignLabelWithHint: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50)),
                  ],
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.bold))),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: _isSending ? null : () async {
                      if (_msgCtrl.text.isEmpty || _timeCtrl.text.isEmpty) return;
                      setStateDialog(() => _isSending = true);
                      await FirebaseFirestore.instance.collection('support_chats').doc('Hospital Announcements').collection('messages').add({
                        'text': _msgCtrl.text.trim(), 'senderName': _staffName, 'manualTime': _timeCtrl.text, 'timestamp': FieldValue.serverTimestamp()
                      });
                      if (context.mounted) { Navigator.pop(context); _showAnimatedSuccess(context, 'Broadcast Live!'); }
                    },
                    child: _isSending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white)) : Text('Post to All Portals', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  )
                ]
            )
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> widgetOptions = [
      const StaffRosterTab(), const AddStaffTab(), const DirectMessagesTab(), const SecurityTab(), const SystemStatusTab(), const ITMaintenanceOversightTab(), const LiveActivityTab(),
      TrainingRecordsTab(staffName: _staffName, userRole: 'IT Admin', userDept: 'Global'),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)], begin: Alignment.topLeft, end: Alignment.bottomRight))),
        title: Text('IT Management Portal', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white)),
        actions: [
          IconButton(icon: const Icon(Icons.campaign, color: Colors.white), tooltip: 'Post Broadcast', onPressed: _showPostBroadcastDialog),
          IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: () { HapticFeedback.mediumImpact(); Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => const LoginScreen()), (route) => false); }),
        ],
      ),
      body: widgetOptions.elementAt(_selectedIndex),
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
                      rippleColor: Colors.grey[300]!, hoverColor: Colors.grey[100]!, gap: 6, activeColor: Colors.white, iconSize: 22,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), duration: const Duration(milliseconds: 400),
                      tabBackgroundColor: const Color(0xFF1B3B6F), color: Colors.grey.shade600, textStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                      tabs: [
                        const GButton(icon: Icons.people_alt_outlined, text: 'Roster'), const GButton(icon: Icons.person_add_alt_1_outlined, text: 'Add Staff'),
                        GButton(icon: Icons.chat_bubble_outline, text: 'Messages', leading: unreadCount > 0 ? Badge(backgroundColor: Colors.red, label: Text(unreadCount.toString(), style: const TextStyle(color: Colors.white)), child: Icon(Icons.chat_bubble_outline, color: _selectedIndex == 2 ? Colors.white : Colors.grey.shade600)) : null),
                        const GButton(icon: Icons.lock_reset_outlined, text: 'Security'), const GButton(icon: Icons.dns_outlined, text: 'System'), const GButton(icon: Icons.handyman_outlined, text: 'Tasks'), const GButton(icon: Icons.history_toggle_off_outlined, text: 'Logs'), const GButton(icon: Icons.school_outlined, text: 'Training')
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

class StaffRosterTab extends StatefulWidget {
  const StaffRosterTab({super.key});
  @override
  State<StaffRosterTab> createState() => _StaffRosterTabState();
}

class _StaffRosterTabState extends State<StaffRosterTab> {
  String _searchQuery = '';
  final List<String> _hospitalRoles = ['Accountant', 'Admin Staff', 'Chief Medical Officer', 'Doctor', 'HOD', 'HR Manager', 'IT Support', 'Lab Technician', 'Medical Officer', 'Nurse', 'Pharmacist', 'Radiologist', 'Receptionist', 'Surgeon', 'Ward Attendant'];
  final List<String> _hospitalDepartments = ['Accident & Emergency (ER)', 'Anesthesiology', 'Cardiology', 'Critical Care (ICU)', 'Dentistry', 'Dermatology', 'ENT (Ear, Nose, Throat)', 'General Surgery', 'Gynecology & Obstetrics', 'IT & Admin', 'Neurology', 'Oncology', 'Orthopedics', 'Outpatient (OPD)', 'Pathology & Lab', 'Pediatrics', 'Pharmacy', 'Radiology', 'Urology', 'General Ward', 'Other'];

  void _showEditStaffSheet(BuildContext context, String docId, Map<String, dynamic> currentData) {
    HapticFeedback.lightImpact();
    String selectedRole = _hospitalRoles.contains(currentData['role']) ? currentData['role'] : _hospitalRoles.first;
    String selectedDept = _hospitalDepartments.contains(currentData['department']) ? currentData['department'] : _hospitalDepartments.first;

    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (context) => StatefulBuilder(builder: (context, setStateSheet) => Container(padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24), decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)), margin: const EdgeInsets.only(bottom: 20)), Text('Edit Profile: ${currentData['name']}', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), const SizedBox(height: 20), DropdownButtonFormField<String>(value: selectedRole, decoration: InputDecoration(labelText: 'Job Role', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: _hospitalRoles.map((r) => DropdownMenuItem(value: r, child: Text(r, style: GoogleFonts.poppins()))).toList(), onChanged: (val) => setStateSheet(() => selectedRole = val!)), const SizedBox(height: 16), DropdownButtonFormField<String>(value: selectedDept, decoration: InputDecoration(labelText: 'Department', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: _hospitalDepartments.map((d) => DropdownMenuItem(value: d, child: Text(d, style: GoogleFonts.poppins()))).toList(), onChanged: (val) => setStateSheet(() => selectedDept = val!)), const SizedBox(height: 24), SizedBox(width: double.infinity, child: ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: Text('Save Changes', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), onPressed: () async { Navigator.pop(context); await FirebaseFirestore.instance.collection('staff').doc(docId).update({'role': selectedRole, 'department': selectedDept, 'lastUpdatedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Staff Profile Edited', 'details': 'Changed ${currentData['name']} to $selectedRole in $selectedDept', 'performedBy': 'IT Admin', 'category': 'system', 'timestamp': FieldValue.serverTimestamp()}); if (mounted) _showAnimatedSuccess(context, 'Profile Updated!'); })), const SizedBox(height: 24)]))));
  }

  void _toggleStaffStatus(String docId, String staffName, bool currentStatus) async {
    HapticFeedback.selectionClick();
    bool newStatus = !currentStatus;
    await FirebaseFirestore.instance.collection('staff').doc(docId).update({'isActive': newStatus, 'lastStatusChangeTimestamp': FieldValue.serverTimestamp()});
    await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Account Status Toggled', 'details': 'Marked $staffName as ${newStatus ? "Active" : "Suspended"}', 'performedBy': 'IT Admin', 'category': 'security', 'timestamp': FieldValue.serverTimestamp()});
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
              var latestMsg = snapshot.data!.docs.first.data() as Map<String, dynamic>;
              String text = latestMsg['text'] ?? ''; String sender = latestMsg['senderName'] ?? 'Admin'; String time = latestMsg['manualTime'] ?? '';
              return Container(margin: const EdgeInsets.only(bottom: 24), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]), child: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.shade100, shape: BoxShape.circle), child: Icon(Icons.campaign, color: Colors.red.shade700, size: 28)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('HOSPITAL BROADCAST', style: GoogleFonts.poppins(color: Colors.red.shade800, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)), Text(time, style: GoogleFonts.poppins(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 10))]), const SizedBox(height: 4), Text(text, style: GoogleFonts.poppins(color: Colors.red.shade900, fontSize: 14, fontWeight: FontWeight.w500)), const SizedBox(height: 6), Text('Posted by: $sender', style: GoogleFonts.poppins(color: Colors.red.shade400, fontSize: 11, fontStyle: FontStyle.italic))]))])).animate().fade(duration: 600.ms).slideY(begin: -0.2, end: 0, curve: Curves.easeOutBack);
            },
          ),

          Text('Hospital Staff Roster', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('Manage active directory and permissions', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]), child: TextField(onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()), style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(hintText: 'Search by name, role, or department...', hintStyle: GoogleFonts.poppins(color: Colors.grey), border: InputBorder.none, icon: const Icon(Icons.search, color: Colors.grey)))),
          const SizedBox(height: 16),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('staff').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No staff records found.', style: GoogleFonts.poppins(color: Colors.grey)));
                var staffDocs = snapshot.data!.docs.where((doc) { var data = doc.data() as Map<String, dynamic>; String name = (data['name'] ?? '').toLowerCase(); String role = (data['role'] ?? '').toLowerCase(); String dept = (data['department'] ?? '').toLowerCase(); return name.contains(_searchQuery) || role.contains(_searchQuery) || dept.contains(_searchQuery); }).toList();
                if (staffDocs.isEmpty) return Center(child: Text('No matching staff found.', style: GoogleFonts.poppins(color: Colors.grey)));

                return ListView.builder(
                  itemCount: staffDocs.length,
                  itemBuilder: (context, index) {
                    var doc = staffDocs[index]; var staff = doc.data() as Map<String, dynamic>; bool isActive = staff['isActive'] ?? true; String lastUpdate = _formatTimestamp(staff['createdAt'] as Timestamp?);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: isActive ? Colors.transparent : Colors.red.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12), leading: CircleAvatar(backgroundColor: isActive ? const Color(0xFF1B3B6F).withOpacity(0.1) : Colors.red.withOpacity(0.1), child: Icon(Icons.person, color: isActive ? const Color(0xFF1B3B6F) : Colors.red)),
                        title: Text(staff['name'] ?? 'Staff', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, decoration: isActive ? TextDecoration.none : TextDecoration.lineThrough)),
                        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${staff['role']} • ${staff['department']}', style: GoogleFonts.poppins(color: Colors.grey.shade800, fontSize: 13, fontWeight: FontWeight.w600)), const SizedBox(height: 4), Text('Added: $lastUpdate', style: GoogleFonts.poppins(color: Colors.grey.shade500, fontSize: 11))]),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(icon: const Icon(Icons.edit_note, color: Colors.blueGrey), onPressed: () => _showEditStaffSheet(context, doc.id, staff)), Switch(value: isActive, activeColor: Colors.green, inactiveThumbColor: Colors.red, inactiveTrackColor: Colors.red.shade100, onChanged: (bool value) => _toggleStaffStatus(doc.id, staff['name'], isActive))]),
                      ),
                    ).animate().fade(duration: 400.ms, delay: (20 * index).ms).slideX(begin: 0.1, end: 0, curve: Curves.easeOutQuad);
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

class AddStaffTab extends StatefulWidget {
  const AddStaffTab({super.key});
  @override
  State<AddStaffTab> createState() => _AddStaffTabState();
}

class _AddStaffTabState extends State<AddStaffTab> {
  final _nameController = TextEditingController(); final _emailController = TextEditingController(); final _customDeptController = TextEditingController(); final _customRoleController = TextEditingController();
  String? _selectedRole; String? _selectedDept; bool _isCustomDept = false; bool _isCustomRole = false; String _generatedID = ''; String _generatedPassword = ''; bool _isLoading = false;
  final List<String> _hospitalRoles = ['Accountant', 'Admin Staff', 'Chief Medical Officer', 'Doctor', 'HOD', 'HR Manager', 'IT Support', 'Lab Technician', 'Medical Officer', 'Nurse', 'Pharmacist', 'Radiologist', 'Receptionist', 'Surgeon', 'Ward Attendant', 'Other (Add Custom)...'];
  final List<String> _hospitalDepartments = ['Accident & Emergency (ER)', 'Anesthesiology', 'Cardiology', 'Critical Care (ICU)', 'Dentistry', 'Dermatology', 'ENT (Ear, Nose, Throat)', 'General Surgery', 'Gynecology & Obstetrics', 'IT & Admin', 'Neurology', 'Oncology', 'Orthopedics', 'Outpatient (OPD)', 'Pathology & Lab', 'Pediatrics', 'Pharmacy', 'Radiology', 'Urology', 'General Ward', 'Other (Add Custom)...'];

  Future<void> _generateCredentials() async {
    if (_nameController.text.isEmpty || _emailController.text.isEmpty || _selectedDept == null || _selectedRole == null) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill out all fields.'), backgroundColor: Colors.red)); return; }
    setState(() => _isLoading = true);
    final tempID = 'EMP-${Random().nextInt(9000) + 1000}'; final tempPassword = 'LC-${Random().nextInt(900000) + 100000}'; String finalDept = _isCustomDept ? _customDeptController.text.trim() : _selectedDept!; String finalRole = _isCustomRole ? _customRoleController.text.trim() : _selectedRole!;
    try {
      FirebaseApp tempApp = await Firebase.initializeApp(name: 'TemporaryRegister', options: Firebase.app().options); UserCredential userCred = await FirebaseAuth.instanceFor(app: tempApp).createUserWithEmailAndPassword(email: _emailController.text.trim(), password: tempPassword);
      await FirebaseFirestore.instance.collection('staff').doc(userCred.user!.uid).set({'id': tempID, 'name': _nameController.text.trim(), 'role': finalRole, 'department': finalDept, 'email': _emailController.text.trim(), 'isActive': true, 'createdAt': FieldValue.serverTimestamp()});
      await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Created New Account', 'details': 'Provisioned $finalRole account for ${_nameController.text.trim()}', 'performedBy': 'IT Admin', 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
      await tempApp.delete(); HapticFeedback.heavyImpact(); if (mounted) _showAnimatedSuccess(context, 'Account Provisioned!');
      setState(() { _generatedID = tempID; _generatedPassword = tempPassword; }); _nameController.clear(); _emailController.clear(); _customDeptController.clear(); _customRoleController.clear(); setState(() { _selectedDept = null; _selectedRole = null; _isCustomDept = false; _isCustomRole = false; }); FocusScope.of(context).unfocus();
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isLoading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Provision New Account', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))]),
            child: Column(
              children: [
                TextField(controller: _nameController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: "Full Name", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 16),
                TextField(controller: _emailController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: "Official Email", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 16),
                DropdownButtonFormField<String>(value: _selectedRole, hint: Text("Select Job Role", style: GoogleFonts.poppins()), dropdownColor: Colors.white, decoration: InputDecoration(labelText: "Job Role", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: _hospitalRoles.map((r) => DropdownMenuItem(value: r, child: Text(r, style: GoogleFonts.poppins(color: Colors.black)))).toList(), onChanged: (val) => setState(() { _selectedRole = val; _isCustomRole = (val == 'Other (Add Custom)...'); })),
                if (_isCustomRole) ...[const SizedBox(height: 16), TextField(controller: _customRoleController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: "Type Custom Job Role", prefixIcon: const Icon(Icons.badge), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.blue.shade50))], const SizedBox(height: 16),
                DropdownButtonFormField<String>(value: _selectedDept, hint: Text("Select Department", style: GoogleFonts.poppins()), dropdownColor: Colors.white, decoration: InputDecoration(labelText: "Department", border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: _hospitalDepartments.map((d) => DropdownMenuItem(value: d, child: Text(d, style: GoogleFonts.poppins(color: Colors.black)))).toList(), onChanged: (val) => setState(() { _selectedDept = val; _isCustomDept = (val == 'Other (Add Custom)...'); })),
                if (_isCustomDept) ...[const SizedBox(height: 16), TextField(controller: _customDeptController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: "Type Custom Department Name", prefixIcon: const Icon(Icons.domain_add), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.blue.shade50))], const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.person_add), onPressed: _isLoading ? null : _generateCredentials, label: Text(_isLoading ? "Connecting to Firebase..." : "Generate Credentials", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              ],
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
          if (_generatedID.isNotEmpty) ...[const SizedBox(height: 32), Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.green.withOpacity(0.3))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('✅ Account Provisioned Successfully', style: GoogleFonts.poppins(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16)), const Divider(), Text('Give these to the employee:', style: GoogleFonts.poppins(color: Colors.grey.shade700)), const SizedBox(height: 8), Text('Hospital ID: $_generatedID', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87)), Text('Temp Password: $_generatedPassword', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black87))])).animate().fade(duration: 300.ms).scale(curve: Curves.easeOutBack)]
        ],
      ),
    );
  }
}

class SecurityTab extends StatefulWidget {
  const SecurityTab({super.key});
  @override
  State<SecurityTab> createState() => _SecurityTabState();
}

class _SecurityTabState extends State<SecurityTab> {
  final _emailController = TextEditingController(); bool _isSending = false;

  Future<void> _sendPasswordReset() async {
    if (_emailController.text.trim().isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter an employee email.'), backgroundColor: Colors.red)); return; }
    setState(() => _isSending = true);
    try { await FirebaseAuth.instance.sendPasswordResetEmail(email: _emailController.text.trim()); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Triggered Password Reset', 'details': 'Reset link sent to ${_emailController.text.trim()}', 'performedBy': 'IT Admin', 'category': 'security', 'timestamp': FieldValue.serverTimestamp()}); HapticFeedback.heavyImpact(); if (mounted) { _showAnimatedSuccess(context, 'Reset link sent to email!'); _emailController.clear(); } } on FirebaseAuthException catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? 'Failed to send reset link'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isSending = false); }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Access & Security', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Manage staff credentials safely', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)), const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.orange.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.orange.withOpacity(0.1), blurRadius: 15, offset: const Offset(0, 5))]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.orange.shade50, shape: BoxShape.circle), child: Icon(Icons.lock_reset, color: Colors.orange.shade700, size: 32)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Password Reset Tool', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Send a secure recovery link', style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey))]))]), const SizedBox(height: 24),
                TextField(controller: _emailController, keyboardType: TextInputType.emailAddress, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: "Employee Email Address", prefixIcon: const Icon(Icons.email_outlined), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: _isSending ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.send), onPressed: _isSending ? null : _sendPasswordReset, label: Text(_isSending ? "Sending Link..." : "Send Secure Reset Link", style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              ],
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
        ],
      ),
    );
  }
}

class SystemStatusTab extends StatefulWidget {
  const SystemStatusTab({super.key});
  @override
  State<SystemStatusTab> createState() => _SystemStatusTabState();
}

class _SystemStatusTabState extends State<SystemStatusTab> {
  int _staffCount = 0; int _patientCount = 0; int _complaintCount = 0; bool _isLoading = true;

  @override
  void initState() { super.initState(); _fetchSystemMetrics(); }

  Future<void> _fetchSystemMetrics() async {
    try {
      final staffSnap = await FirebaseFirestore.instance.collection('staff').get(); final patientSnap = await FirebaseFirestore.instance.collection('patients').where('status', isEqualTo: 'Active').get(); final complaintSnap = await FirebaseFirestore.instance.collection('complaints').get();
      if (mounted) setState(() { _staffCount = staffSnap.docs.length; _patientCount = patientSnap.docs.length; _complaintCount = complaintSnap.docs.length; _isLoading = false; });
    } catch (e) { if (mounted) setState(() => _isLoading = false); }
  }

  void _showDetailsSheet(String title, Query query, Widget Function(Map<String, dynamic>) buildRow) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (context) => Container(height: MediaQuery.of(context).size.height * 0.75, decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))), child: Column(children: [Padding(padding: const EdgeInsets.symmetric(vertical: 12.0), child: Container(width: 50, height: 6, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))), Padding(padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0), child: Align(alignment: Alignment.centerLeft, child: Text(title, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))))), const Divider(), Expanded(child: StreamBuilder<QuerySnapshot>(stream: query.snapshots(), builder: (context, snapshot) { if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator()); if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No records found.', style: GoogleFonts.poppins(color: Colors.grey))); return ListView.builder(padding: const EdgeInsets.all(16), itemCount: snapshot.data!.docs.length, itemBuilder: (context, index) { var data = snapshot.data!.docs[index].data() as Map<String, dynamic>; return buildRow(data).animate().fade(duration: 300.ms, delay: (50 * index).ms).slideX(begin: 0.1, end: 0); }); }))])));
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.2), width: 1.5)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Icon(icon, color: color, size: 32), if (onTap != null) Icon(Icons.open_in_new, color: Colors.grey.shade400, size: 16)]), const SizedBox(height: 16), Text(value, style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: color)), const SizedBox(height: 4), Text(title, style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600))]))));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('System Health & Status', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), const SizedBox(height: 24),
          Row(children: [Expanded(child: _buildMetricCard('Staff Accounts', _isLoading ? '...' : _staffCount.toString(), Icons.badge, Colors.blue, onTap: () => _showDetailsSheet('All Staff Accounts', FirebaseFirestore.instance.collection('staff').orderBy('name'), (data) => Card(margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: CircleAvatar(backgroundColor: Colors.blue.withOpacity(0.2), child: const Icon(Icons.person, color: Colors.blue)), title: Text(data['name'] ?? 'Unknown', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)), subtitle: Text('${data['role']} • ${data['department']}', style: GoogleFonts.poppins(color: Colors.grey)), trailing: Text(data['isActive'] == true ? 'Active' : 'Offline', style: GoogleFonts.poppins(color: data['isActive'] == true ? Colors.green : Colors.red, fontWeight: FontWeight.bold))))))), const SizedBox(width: 16), Expanded(child: _buildMetricCard('Active Patients', _isLoading ? '...' : _patientCount.toString(), Icons.bed, Colors.green, onTap: () => _showDetailsSheet('Active Patients', FirebaseFirestore.instance.collection('patients').where('status', isEqualTo: 'Active'), (data) => Card(margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: CircleAvatar(backgroundColor: Colors.green.shade100, child: const Icon(Icons.bed, color: Colors.green)), title: Text(data['name'] ?? 'Unknown', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)), subtitle: Text('Bed: ${data['bedNumber']} • Condition: ${data['condition']}', style: GoogleFonts.poppins(color: Colors.grey)), trailing: Text(data['department'] ?? '', style: GoogleFonts.poppins(fontSize: 10)))))))]), const SizedBox(height: 16),
          Row(children: [Expanded(child: _buildMetricCard('Total Tickets', _isLoading ? '...' : _complaintCount.toString(), Icons.confirmation_number, Colors.purple, onTap: () => _showDetailsSheet('All Maintenance Tickets', FirebaseFirestore.instance.collection('complaints'), (data) => Card(margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: CircleAvatar(backgroundColor: Colors.purple.shade100, child: const Icon(Icons.build, color: Colors.purple)), title: Text(data['title'] ?? 'No Title', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)), subtitle: Text('Status: ${data['status']} • Zone: ${data['department']}', style: GoogleFonts.poppins(color: Colors.grey)), trailing: Text(data['status'] == 'Resolved' ? 'Done' : 'Active', style: GoogleFonts.poppins(color: data['status'] == 'Resolved' ? Colors.green : Colors.orange, fontWeight: FontWeight.bold))))))), const SizedBox(width: 16), Expanded(child: _buildMetricCard('Server Status', 'Online', Icons.dns, const Color(0xFF1B3B6F)))]).animate().fade(duration: 400.ms).slideY(begin: 0.1, end: 0),
        ],
      ),
    );
  }
}

class ITMaintenanceOversightTab extends StatefulWidget {
  const ITMaintenanceOversightTab({super.key});
  @override
  State<ITMaintenanceOversightTab> createState() => _ITMaintenanceOversightTabState();
}

class _ITMaintenanceOversightTabState extends State<ITMaintenanceOversightTab> {
  Future<void> _updateTicketStatus(String docId, String newStatus, Color color, IconData icon, String ticketTitle) async {
    HapticFeedback.heavyImpact();
    await FirebaseFirestore.instance.collection('complaints').doc(docId).update({'status': newStatus, 'lastUpdatedTimestamp': FieldValue.serverTimestamp()});
    await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Issue Status Updated', 'details': 'IT Admin marked "$ticketTitle" as $newStatus.', 'performedBy': 'IT Admin', 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
    if (mounted) _showAnimatedSuccess(context, 'Marked as $newStatus', color: color, icon: icon);
  }

  Color _getStatusColor(String status) { if (status == 'Resolved') return Colors.green; if (status == 'In Progress') return Colors.blue; return Colors.orange; }
  IconData _getStatusIcon(String status) { if (status == 'Resolved') return Icons.check_circle; if (status == 'In Progress') return Icons.engineering; return Icons.warning_amber_rounded; }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20), Text('Global Maintenance', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Track facility issues across all departments', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)), const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('complaints').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No active issues reported.', style: GoogleFonts.poppins(color: Colors.grey.shade600)));
                final complaints = snapshot.data!.docs.toList();
                complaints.sort((a, b) { String statusA = (a.data() as Map<String, dynamic>)['status'] ?? ''; String statusB = (b.data() as Map<String, dynamic>)['status'] ?? ''; int getRank(String s) { if (s == 'Pending') return 1; if (s == 'In Progress') return 2; return 3; } return getRank(statusA).compareTo(getRank(statusB)); });

                return ListView.builder(
                  itemCount: complaints.length,
                  itemBuilder: (context, index) {
                    var doc = complaints[index]; var data = doc.data() as Map<String, dynamic>; String status = data['status'] ?? 'Pending'; String title = data['title'] ?? 'Issue'; Color statusColor = _getStatusColor(status); String lastUpdate = _formatTimestamp(data['timestamp'] as Timestamp?);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Slidable(
                        startActionPane: ActionPane(motion: const StretchMotion(), children: [SlidableAction(onPressed: (context) => _updateTicketStatus(doc.id, 'In Progress', Colors.blue, Icons.engineering, title), backgroundColor: Colors.blue, foregroundColor: Colors.white, icon: Icons.engineering, label: 'In Progress', borderRadius: BorderRadius.circular(16))]),
                        endActionPane: ActionPane(motion: const StretchMotion(), children: [SlidableAction(onPressed: (context) => _updateTicketStatus(doc.id, 'Resolved', Colors.green, Icons.check_circle, title), backgroundColor: Colors.green, foregroundColor: Colors.white, icon: Icons.check_circle, label: 'Resolve', borderRadius: BorderRadius.circular(16)), SlidableAction(onPressed: (context) => _updateTicketStatus(doc.id, 'Pending', Colors.orange, Icons.pause_circle_filled, title), backgroundColor: Colors.orange, foregroundColor: Colors.white, icon: Icons.pause_circle_filled, label: 'Pending', borderRadius: BorderRadius.circular(16))]),
                        child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: statusColor.withOpacity(0.3), width: 1.5), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]), child: ListTile(contentPadding: const EdgeInsets.all(16), leading: CircleAvatar(backgroundColor: statusColor.withOpacity(0.15), child: Icon(_getStatusIcon(status), color: statusColor)), title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)), subtitle: Padding(padding: const EdgeInsets.only(top: 8.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(data['description'] ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 13)), const SizedBox(height: 6), Text('Last Updated: $lastUpdate', style: GoogleFonts.poppins(color: Colors.grey.shade800, fontSize: 11, fontWeight: FontWeight.bold)), const SizedBox(height: 12), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('Zone: ${data['department']} • By: ${data['submittedBy']}', style: GoogleFonts.poppins(color: Colors.grey.shade500, fontSize: 11)), Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text(status, style: GoogleFonts.poppins(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)))])])))),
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

// --- NEW PDF EXPORT IN LIVE ACTIVITY TAB ---
class LiveActivityTab extends StatefulWidget {
  const LiveActivityTab({super.key});
  @override
  State<LiveActivityTab> createState() => _LiveActivityTabState();
}

class _LiveActivityTabState extends State<LiveActivityTab> {
  String _searchQuery = '';

  Map<String, dynamic> _getLogStyle(String category) {
    switch (category) { case 'clinical': return {'color': Colors.blue, 'icon': Icons.medical_services}; case 'security': return {'color': Colors.red, 'icon': Icons.security}; case 'system': return {'color': Colors.orange, 'icon': Icons.settings_system_daydream}; case 'auth': return {'color': Colors.green, 'icon': Icons.login}; default: return {'color': Colors.grey.shade700, 'icon': Icons.history}; }
  }

  // UPDATED METHOD: GENERATES AND DOWNLOADS PDF
  Future<void> _exportLogsToPDF() async {
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Generating PDF Document...'), duration: Duration(seconds: 1)));

    try {
      final snap = await FirebaseFirestore.instance.collection('activity_logs').orderBy('timestamp', descending: true).limit(500).get();

      final pdf = pw.Document();

      final headers = ['Date/Time', 'Action', 'Performed By', 'Category', 'Details'];
      final data = <List<String>>[];

      for (var doc in snap.docs) {
        var log = doc.data() as Map<String, dynamic>;
        String timeStr = _formatTimestamp(log['timestamp'] as Timestamp?);
        data.add([
          timeStr,
          log['action']?.toString() ?? '',
          log['performedBy']?.toString() ?? '',
          log['category']?.toString() ?? '',
          log['details']?.toString() ?? '',
        ]);
      }

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return [
              pw.Header(
                level: 0,
                child: pw.Text('Hospital Live Audit Trail', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
              ),
              pw.SizedBox(height: 10),
              pw.Text('Generated on: ${_formatTimestamp(Timestamp.now())}'),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                headers: headers,
                data: data,
                headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
                headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
                rowDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300))),
                cellPadding: const pw.EdgeInsets.all(8),
                cellStyle: const pw.TextStyle(fontSize: 10),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2),
                  1: const pw.FlexColumnWidth(2),
                  2: const pw.FlexColumnWidth(2),
                  3: const pw.FlexColumnWidth(1.5),
                  4: const pw.FlexColumnWidth(3),
                },
              ),
            ];
          },
        ),
      );

      // This will automatically prompt a download on Web, and Share on Mobile
      await Printing.sharePdf(bytes: await pdf.save(), filename: 'Hospital_Audit_Logs_${DateTime.now().millisecondsSinceEpoch}.pdf');

      if (mounted) _showAnimatedSuccess(context, 'PDF Exported Successfully!');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export Failed: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Live Audit Trail', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
                      Text('Real-time monitoring of app activity', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey))
                    ]
                ),
                // UPDATED BUTTON TO PDF
                IconButton(icon: const Icon(Icons.picture_as_pdf_rounded, color: Color(0xFF1B3B6F), size: 28), tooltip: 'Download PDF Report', onPressed: _exportLogsToPDF)
              ]
          ),
          const SizedBox(height: 16),
          Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]), child: TextField(onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()), style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(hintText: 'Search actions, staff, or details...', hintStyle: GoogleFonts.poppins(color: Colors.grey), border: InputBorder.none, icon: const Icon(Icons.search, color: Colors.grey)))), const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('activity_logs').orderBy('timestamp', descending: true).limit(200).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No activity recorded yet.', style: GoogleFonts.poppins(color: Colors.grey.shade500)));
                var logs = snapshot.data!.docs.where((doc) { var data = doc.data() as Map<String, dynamic>; String action = (data['action'] ?? '').toString().toLowerCase(); String performedBy = (data['performedBy'] ?? '').toString().toLowerCase(); String details = (data['details'] ?? '').toString().toLowerCase(); return action.contains(_searchQuery) || performedBy.contains(_searchQuery) || details.contains(_searchQuery); }).toList();
                if (logs.isEmpty) return Center(child: Text('No matching logs found.', style: GoogleFonts.poppins(color: Colors.grey.shade500)));

                return ListView.builder(
                  itemCount: logs.length,
                  itemBuilder: (context, index) {
                    var data = logs[index].data() as Map<String, dynamic>; String action = data['action'] ?? 'System Event'; String details = data['details'] ?? ''; String performedBy = data['performedBy'] ?? 'Unknown User'; String category = data['category'] ?? 'default'; String timeStr = _formatTimestamp(data['timestamp'] as Timestamp?); var style = _getLogStyle(category); Color logColor = style['color']; IconData logIcon = style['icon'];
                    return Container(margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: logColor.withOpacity(0.1)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2))]), child: ListTile(contentPadding: const EdgeInsets.all(16), leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: logColor.withOpacity(0.1), shape: BoxShape.circle), child: Icon(logIcon, color: logColor, size: 24)), title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Expanded(child: Text(action, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14))), Text(timeStr, style: GoogleFonts.poppins(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.w500))]), subtitle: Padding(padding: const EdgeInsets.only(top: 6.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [if (details.isNotEmpty) Text(details, style: GoogleFonts.poppins(color: Colors.black87, fontSize: 13)), const SizedBox(height: 6), Row(children: [Icon(Icons.person, size: 12, color: Colors.grey.shade500), const SizedBox(width: 4), Text(performedBy, style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 11, fontStyle: FontStyle.italic))])]))));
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

class TrainingRecordsTab extends StatefulWidget {
  final String staffName;
  final String userRole;
  final String userDept;

  const TrainingRecordsTab({super.key, required this.staffName, required this.userRole, required this.userDept});
  @override
  State<TrainingRecordsTab> createState() => _TrainingRecordsTabState();
}

class _TrainingRecordsTabState extends State<TrainingRecordsTab> {
  final _titleController = TextEditingController();
  final _dateController = TextEditingController();
  final _attendeesController = TextEditingController();
  String? _selectedType;
  String? _selectedDept;
  bool _isSubmitting = false;

  final List<String> _trainingTypes = ['Emergency Drill', 'Clinical Workshop', 'Safety Seminar', 'System Training', 'Other'];
  final List<String> _hospitalDepartments = ['All Departments', 'Accident & Emergency (ER)', 'Anesthesiology', 'Cardiology', 'Critical Care (ICU)', 'Dentistry', 'Dermatology', 'ENT (Ear, Nose, Throat)', 'General Surgery', 'Gynecology & Obstetrics', 'IT & Admin', 'Neurology', 'Oncology', 'Orthopedics', 'Outpatient (OPD)', 'Pathology & Lab', 'Pediatrics', 'Pharmacy', 'Radiology', 'Urology', 'General Ward', 'Other'];

  void _showAddTrainingDialog() {
    HapticFeedback.lightImpact();
    bool isGlobalAdmin = widget.userRole == 'IT Admin';
    if (!isGlobalAdmin) _selectedDept = widget.userDept;

    showDialog(context: context, barrierDismissible: false, builder: (context) => StatefulBuilder(builder: (context, setStateDialog) => AlertDialog(
        backgroundColor: Colors.white, surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Log Training Session', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: _titleController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Title (e.g. Code Blue Drill)', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), filled: true, fillColor: Colors.grey.shade50, prefixIcon: const Icon(Icons.title, color: Colors.grey), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(value: _selectedType, dropdownColor: Colors.white, decoration: InputDecoration(labelText: 'Training Type', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), filled: true, fillColor: Colors.grey.shade50, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: _trainingTypes.map((t) => DropdownMenuItem(value: t, child: Text(t, style: GoogleFonts.poppins(color: Colors.black)))).toList(), onChanged: (val) => setStateDialog(() => _selectedType = val)),
                  const SizedBox(height: 12),
                  if (isGlobalAdmin) ...[DropdownButtonFormField<String>(value: _selectedDept, dropdownColor: Colors.white, decoration: InputDecoration(labelText: 'Target Department', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), filled: true, fillColor: Colors.grey.shade50, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: _hospitalDepartments.map((d) => DropdownMenuItem(value: d, child: Text(d, style: GoogleFonts.poppins(color: Colors.black)))).toList(), onChanged: (val) => setStateDialog(() => _selectedDept = val))] else ...[TextField(controller: TextEditingController(text: widget.userDept), readOnly: true, style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold), decoration: InputDecoration(labelText: 'Target Department (Locked)', labelStyle: GoogleFonts.poppins(color: Colors.blue.shade700), filled: true, fillColor: Colors.blue.shade50, prefixIcon: const Icon(Icons.domain, color: Colors.blue), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))],
                  const SizedBox(height: 12),
                  TextField(controller: _dateController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Date (e.g. July 15, 2026)', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), filled: true, fillColor: Colors.grey.shade50, prefixIcon: const Icon(Icons.calendar_today, color: Colors.grey), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                  const SizedBox(height: 12),
                  TextField(controller: _attendeesController, maxLines: 3, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Attendees / Notes', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), filled: true, fillColor: Colors.grey.shade50, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))
                ])
        ),
        actions: [
          TextButton(onPressed: () { _titleController.clear(); _dateController.clear(); _attendeesController.clear(); _selectedType = null; if(isGlobalAdmin) _selectedDept = null; Navigator.pop(context); }, child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.bold))),
          ElevatedButton(
              onPressed: _isSubmitting ? null : () async {
                if (_titleController.text.isEmpty || _selectedType == null || _selectedDept == null) return;
                setStateDialog(() => _isSubmitting = true);
                try {
                  await FirebaseFirestore.instance.collection('training_records').add({'title': _titleController.text.trim(), 'type': _selectedType, 'department': _selectedDept, 'date': _dateController.text.trim(), 'attendees': _attendeesController.text.trim(), 'loggedBy': widget.staffName, 'timestamp': FieldValue.serverTimestamp()});
                  await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Training Logged', 'details': 'Logged ${_titleController.text.trim()} for $_selectedDept', 'performedBy': widget.staffName, 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
                  if (context.mounted) { Navigator.pop(context); _showAnimatedSuccess(context, 'Training Record Saved!'); _titleController.clear(); _dateController.clear(); _attendeesController.clear(); _selectedType = null; if(isGlobalAdmin) _selectedDept = null; }
                } finally { setStateDialog(() => _isSubmitting = false); }
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: _isSubmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text('Save Record', style: GoogleFonts.poppins(fontWeight: FontWeight.w600))
          )
        ]
    )));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, floatingActionButton: FloatingActionButton.extended(onPressed: _showAddTrainingDialog, backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, icon: const Icon(Icons.add), label: Text('Log Session', style: GoogleFonts.poppins(fontWeight: FontWeight.w600))),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20), Text('Training & Seminars', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Hospital compliance and continued learning', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)), const SizedBox(height: 24),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('training_records').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No training records found.', style: GoogleFonts.poppins(color: Colors.grey)));

                  var records = snapshot.data!.docs.where((doc) {
                    if (widget.userRole == 'IT Admin') return true;
                    var data = doc.data() as Map<String, dynamic>;
                    return data['department'] == widget.userDept || data['department'] == 'All Departments';
                  }).toList();

                  if (records.isEmpty) return Center(child: Text('No training records for this department.', style: GoogleFonts.poppins(color: Colors.grey)));

                  records.sort((a, b) {
                    Timestamp? tA = (a.data() as Map<String, dynamic>)['timestamp'] as Timestamp?; Timestamp? tB = (b.data() as Map<String, dynamic>)['timestamp'] as Timestamp?;
                    if (tA == null && tB == null) return 0; if (tA == null) return -1; if (tB == null) return 1; return tB.compareTo(tA);
                  });

                  return ListView.builder(
                    itemCount: records.length,
                    itemBuilder: (context, index) {
                      var doc = records[index]; var data = doc.data() as Map<String, dynamic>; Color typeColor = Colors.blue; IconData typeIcon = Icons.school; if (data['type'] == 'Emergency Drill') { typeColor = Colors.red; typeIcon = Icons.warning; } else if (data['type'] == 'Safety Seminar') { typeColor = Colors.orange; typeIcon = Icons.health_and_safety; }
                      return Container(margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: typeColor.withOpacity(0.3)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]), child: ListTile(contentPadding: const EdgeInsets.all(16), leading: CircleAvatar(backgroundColor: typeColor.withOpacity(0.15), child: Icon(typeIcon, color: typeColor)), title: Text(data['title'] ?? 'Training', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)), subtitle: Padding(padding: const EdgeInsets.only(top: 8.0), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Date: ${data['date']}', style: GoogleFonts.poppins(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 13)), const SizedBox(height: 4), Text(data['attendees'] ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 13)), const SizedBox(height: 8), Text('Dept: ${data['department'] ?? 'All'}', style: GoogleFonts.poppins(color: Colors.grey.shade800, fontSize: 11, fontWeight: FontWeight.bold)), Text('Logged by: ${data['loggedBy']}', style: GoogleFonts.poppins(color: Colors.grey.shade500, fontSize: 11, fontStyle: FontStyle.italic))])) )).animate().fade(duration: 400.ms, delay: (50 * index).ms).slideY(begin: 0.1, end: 0);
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