import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'main.dart';
import 'direct_messages.dart';

// --- BULLETPROOF ANIMATION HELPER ---
void _showAnimatedSuccess(BuildContext context, String message, {Color color = Colors.green, IconData icon = Icons.check_circle}) {
  showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        // The popup safely manages its own context to prevent crashes when lists re-sort
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (dialogContext.mounted) {
            Navigator.pop(dialogContext);
          }
        });

        return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: color, size: 90).animate().scale(duration: 500.ms, curve: Curves.easeOutBack),
                    const SizedBox(height: 24),
                    Text(message, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F)))
                  ],
                )
            )
        );
      }
  );
}

class HRDashboard extends StatefulWidget {
  const HRDashboard({super.key});
  @override
  State<HRDashboard> createState() => _HRDashboardState();
}

class _HRDashboardState extends State<HRDashboard> {
  int _selectedIndex = 0;
  String _hrName = "Loading...";
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    if (currentUser != null) {
      DocumentSnapshot profile = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (profile.exists && mounted) setState(() => _hrName = profile['name'] ?? 'HR Manager');
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      StaffDirectoryTab(hrName: _hrName),
      ComplianceTab(hrName: _hrName),
      RecruitmentTab(hrName: _hrName),
      const DirectMessagesTab(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)], begin: Alignment.topLeft, end: Alignment.bottomRight))),
        title: Text('Human Resources', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white)),
        actions: [
          IconButton(
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: () async {
                HapticFeedback.mediumImpact();
                await FirebaseAuth.instance.signOut();
                if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
              }
          )
        ],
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
                      rippleColor: Colors.grey[300]!, hoverColor: Colors.grey[100]!, gap: 6, activeColor: Colors.white, iconSize: 22, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), duration: const Duration(milliseconds: 400), tabBackgroundColor: const Color(0xFF1B3B6F), color: Colors.grey.shade600, textStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                      tabs: [
                        const GButton(icon: Icons.badge_outlined, text: 'Directory'),
                        const GButton(icon: Icons.verified_user_outlined, text: 'Compliance'),
                        const GButton(icon: Icons.work_outline, text: 'Recruitment'),
                        GButton(
                            icon: Icons.chat_bubble_outline,
                            text: 'Messages',
                            leading: unreadCount > 0
                                ? Badge(
                                backgroundColor: Colors.red,
                                label: Text(unreadCount.toString(), style: const TextStyle(color: Colors.white)),
                                child: Icon(Icons.chat_bubble_outline, color: _selectedIndex == 3 ? Colors.white : Colors.grey.shade600)
                            )
                                : null
                        )
                      ],
                      selectedIndex: _selectedIndex,
                      onTabChange: (index) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedIndex = index);
                      },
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

class StaffDirectoryTab extends StatefulWidget {
  final String hrName;
  const StaffDirectoryTab({super.key, required this.hrName});
  @override
  State<StaffDirectoryTab> createState() => _StaffDirectoryTabState();
}

class _StaffDirectoryTabState extends State<StaffDirectoryTab> {
  String _searchQuery = "";

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),

          // --- BROADCAST BANNER ---
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('support_chats').doc('Hospital Announcements').collection('messages').orderBy('timestamp', descending: true).limit(1).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
              var latestMsg = snapshot.data!.docs.first.data() as Map<String, dynamic>;
              String text = latestMsg['text'] ?? '';
              String sender = latestMsg['senderName'] ?? 'Admin';
              String time = latestMsg['manualTime'] ?? '';

              return Container(
                  margin: const EdgeInsets.only(bottom: 24),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]),
                  child: Row(
                      children: [
                        Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.shade100, shape: BoxShape.circle), child: Icon(Icons.campaign, color: Colors.red.shade700, size: 28)),
                        const SizedBox(width: 16),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('HOSPITAL BROADCAST', style: GoogleFonts.poppins(color: Colors.red.shade800, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
                                        Text(time, style: GoogleFonts.poppins(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 10))
                                      ]
                                  ),
                                  const SizedBox(height: 4),
                                  Text(text, style: GoogleFonts.poppins(color: Colors.red.shade900, fontSize: 14, fontWeight: FontWeight.w500)),
                                  const SizedBox(height: 6),
                                  Text('Posted by: $sender', style: GoogleFonts.poppins(color: Colors.red.shade400, fontSize: 11, fontStyle: FontStyle.italic))
                                ]
                            )
                        )
                      ]
                  )
              ).animate().fade(duration: 600.ms).slideY(begin: -0.2, end: 0, curve: Curves.easeOutBack);
            },
          ),

          Text('Global Directory', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('Search active hospital personnel', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 16),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
              child: TextField(
                  onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                  style: GoogleFonts.poppins(color: Colors.black),
                  decoration: InputDecoration(hintText: 'Search by name, role, or department...', hintStyle: GoogleFonts.poppins(color: Colors.grey), border: InputBorder.none, icon: const Icon(Icons.search, color: Colors.grey))
              )
          ),
          const SizedBox(height: 20),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('staff').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No staff found.', style: GoogleFonts.poppins(color: Colors.grey)));

                var staffList = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  String name = (data['name'] ?? '').toLowerCase();
                  String role = (data['role'] ?? '').toLowerCase();
                  String dept = (data['department'] ?? '').toLowerCase();
                  return name.contains(_searchQuery) || role.contains(_searchQuery) || dept.contains(_searchQuery);
                }).toList();

                if (staffList.isEmpty) return Center(child: Text('No matching personnel found.', style: GoogleFonts.poppins(color: Colors.grey)));

                return ListView.builder(
                  itemCount: staffList.length,
                  itemBuilder: (context, index) {
                    var staff = staffList[index].data() as Map<String, dynamic>;
                    bool isActive = staff['isActive'] ?? true;

                    return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]),
                        child: ListTile(
                            contentPadding: const EdgeInsets.all(12),
                            leading: CircleAvatar(
                                backgroundColor: Colors.primaries[(staff['name'] ?? 'A').length % Colors.primaries.length].withOpacity(0.2),
                                child: Text((staff['name'] ?? 'U')[0].toUpperCase(), style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.primaries[(staff['name'] ?? 'A').length % Colors.primaries.length]))
                            ),
                            title: Text(staff['name'] ?? 'Unknown', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                            subtitle: Text('${staff['role']} • ${staff['department']}', style: GoogleFonts.poppins(color: Colors.grey.shade700)),
                            trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(color: isActive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                                child: Text(isActive ? 'Active' : 'Offline', style: GoogleFonts.poppins(color: isActive ? Colors.green : Colors.red, fontSize: 12, fontWeight: FontWeight.bold))
                            )
                        )
                    ).animate().fade(duration: 400.ms, delay: (20 * index).ms).slideX(begin: 0.05, end: 0);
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

class ComplianceTab extends StatelessWidget {
  final String hrName;
  const ComplianceTab({super.key, required this.hrName});

  Future<void> _updateCompliance(BuildContext context, String docId, String status, Color color, String staffName) async {
    HapticFeedback.heavyImpact();

    // Fire the success dialog immediately so the UI doesn't crash when the list re-sorts
    _showAnimatedSuccess(context, 'Status Updated to $status', color: color, icon: Icons.verified);

    try {
      await FirebaseFirestore.instance.collection('staff').doc(docId).update({'complianceStatus': status});
      await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Compliance Updated', 'details': 'Marked $staffName credentials as $status', 'performedBy': hrName, 'category': 'security', 'timestamp': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint("Compliance Update Error: $e");
    }
  }

  Color _getComplianceColor(String status) {
    if (status == 'Verified') return Colors.green;
    if (status == 'Expired' || status == 'Suspended') return Colors.red;
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Text('Staff Compliance', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('Track medical licenses & certifications', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('staff').orderBy('name').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error loading data', style: GoogleFonts.poppins(color: Colors.red)));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No staff found.', style: GoogleFonts.poppins(color: Colors.grey)));

                var staffList = snapshot.data!.docs.toList();

                // Keep the sorting logic
                staffList.sort((a, b) {
                  String statA = (a.data() as Map<String, dynamic>)['complianceStatus'] ?? 'Pending Docs';
                  String statB = (b.data() as Map<String, dynamic>)['complianceStatus'] ?? 'Pending Docs';
                  int getRank(String s) { if (s == 'Expired') return 1; if (s == 'Pending Docs') return 2; return 3; }
                  return getRank(statA).compareTo(getRank(statB));
                });

                return ListView.builder(
                  itemCount: staffList.length,
                  itemBuilder: (context, index) {
                    var doc = staffList[index];
                    var staff = doc.data() as Map<String, dynamic>;
                    String name = staff['name'] ?? 'Unknown';
                    String role = staff['role'] ?? 'Staff';
                    String complianceStatus = staff['complianceStatus'] ?? 'Pending Docs';
                    Color statusColor = _getComplianceColor(complianceStatus);

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Slidable(
                        startActionPane: ActionPane(
                            motion: const StretchMotion(),
                            children: [
                              SlidableAction(onPressed: (context) => _updateCompliance(context, doc.id, 'Verified', Colors.green, name), backgroundColor: Colors.green, foregroundColor: Colors.white, icon: Icons.check_circle, label: 'Verify', borderRadius: BorderRadius.circular(16))
                            ]
                        ),
                        endActionPane: ActionPane(
                            motion: const StretchMotion(),
                            children: [
                              SlidableAction(onPressed: (context) => _updateCompliance(context, doc.id, 'Pending Docs', Colors.orange, name), backgroundColor: Colors.orange, foregroundColor: Colors.white, icon: Icons.hourglass_empty, label: 'Pending', borderRadius: BorderRadius.circular(16)),
                              SlidableAction(onPressed: (context) => _updateCompliance(context, doc.id, 'Expired', Colors.red, name), backgroundColor: Colors.red, foregroundColor: Colors.white, icon: Icons.cancel, label: 'Expired', borderRadius: BorderRadius.circular(16))
                            ]
                        ),
                        child: Container(
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: statusColor.withOpacity(0.3), width: 1.5), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]),
                            child: ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                leading: CircleAvatar(backgroundColor: statusColor.withOpacity(0.15), child: Icon(Icons.assignment_ind, color: statusColor)),
                                title: Text(name, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                                subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(role, style: GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 13)),
                                          Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                              child: Text(complianceStatus, style: GoogleFonts.poppins(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold))
                                          )
                                        ]
                                    )
                                )
                            )
                        ),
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

class RecruitmentTab extends StatefulWidget {
  final String hrName;
  const RecruitmentTab({super.key, required this.hrName});
  @override
  State<RecruitmentTab> createState() => _RecruitmentTabState();
}

class _RecruitmentTabState extends State<RecruitmentTab> {
  final _titleController = TextEditingController();
  final _deptController = TextEditingController();
  final _descController = TextEditingController();

  void _showAddVacancyDialog() {
    HapticFeedback.lightImpact();
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('Post New Vacancy', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: _titleController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Job Title', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50)),
                      const SizedBox(height: 12),
                      TextField(controller: _deptController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Department', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50)),
                      const SizedBox(height: 12),
                      TextField(controller: _descController, maxLines: 3, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Description', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50))
                    ]
                )
            ),
            actions: [
              TextButton(
                  onPressed: () {
                    _titleController.clear(); _deptController.clear(); _descController.clear(); Navigator.pop(context);
                  },
                  child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.bold))
              ),
              ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  onPressed: () async {
                    if (_titleController.text.isEmpty || _deptController.text.isEmpty) return;
                    await FirebaseFirestore.instance.collection('job_postings').add({'title': _titleController.text.trim(), 'department': _deptController.text.trim(), 'description': _descController.text.trim(), 'status': 'Open', 'postedBy': widget.hrName, 'timestamp': FieldValue.serverTimestamp()});
                    await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'New Job Posted', 'details': 'Opened vacancy for ${_titleController.text.trim()} in ${_deptController.text.trim()}', 'performedBy': widget.hrName, 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
                    if (context.mounted) {
                      Navigator.pop(context);
                      _showAnimatedSuccess(context, 'Vacancy Posted!');
                      _titleController.clear(); _deptController.clear(); _descController.clear();
                    }
                  },
                  child: Text('Post Job', style: GoogleFonts.poppins(fontWeight: FontWeight.bold))
              )
            ]
        )
    );
  }

  Future<void> _updateJobStatus(BuildContext context, String docId, String newStatus, String jobTitle) async {
    HapticFeedback.heavyImpact();

    // Show Success Instantly to prevent list-sorting crash
    _showAnimatedSuccess(context, 'Marked as $newStatus', color: newStatus == 'Filled' ? Colors.green : Colors.red, icon: newStatus == 'Filled' ? Icons.check_circle : Icons.cancel);

    try {
      await FirebaseFirestore.instance.collection('job_postings').doc(docId).update({'status': newStatus});
      await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Vacancy Updated', 'details': 'Marked job "$jobTitle" as $newStatus', 'performedBy': widget.hrName, 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
    } catch (e) {
      debugPrint("Update Job Status Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: _showAddVacancyDialog, backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, icon: const Icon(Icons.add), label: Text('Post Vacancy', style: GoogleFonts.poppins(fontWeight: FontWeight.w600))),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text('Recruitment', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
            Text('Manage internal hospital job postings', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 24),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('job_postings').orderBy('timestamp', descending: true).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No active job postings.', style: GoogleFonts.poppins(color: Colors.grey.shade500)));

                  final postings = snapshot.data!.docs;

                  return ListView.builder(
                    itemCount: postings.length,
                    itemBuilder: (context, index) {
                      var doc = postings[index];
                      var data = doc.data() as Map<String, dynamic>;
                      String status = data['status'] ?? 'Open';
                      bool isOpen = status == 'Open';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Slidable(
                          startActionPane: ActionPane(
                              motion: const StretchMotion(),
                              children: [
                                SlidableAction(onPressed: (context) => _updateJobStatus(context, doc.id, 'Filled', data['title'] ?? ''), backgroundColor: Colors.green, foregroundColor: Colors.white, icon: Icons.how_to_reg, label: 'Mark Filled', borderRadius: BorderRadius.circular(16))
                              ]
                          ),
                          endActionPane: ActionPane(
                              motion: const StretchMotion(),
                              children: [
                                SlidableAction(onPressed: (context) => _updateJobStatus(context, doc.id, 'Closed', data['title'] ?? ''), backgroundColor: Colors.red, foregroundColor: Colors.white, icon: Icons.cancel, label: 'Close', borderRadius: BorderRadius.circular(16))
                              ]
                          ),
                          child: Container(
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: isOpen ? Colors.blue.shade200 : Colors.grey.shade300, width: 1.5), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]),
                              child: ListTile(
                                  contentPadding: const EdgeInsets.all(16),
                                  leading: CircleAvatar(backgroundColor: isOpen ? Colors.blue.withOpacity(0.15) : Colors.grey.withOpacity(0.15), child: Icon(Icons.work, color: isOpen ? Colors.blue : Colors.grey)),
                                  title: Text(data['title'] ?? 'Position', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: isOpen ? Colors.black87 : Colors.grey)),
                                  subtitle: Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('Dept: ${data['department']}', style: GoogleFonts.poppins(color: Colors.black87, fontSize: 13, fontWeight: FontWeight.w600)),
                                            const SizedBox(height: 4),
                                            Text(data['description'] ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontSize: 12)),
                                            const SizedBox(height: 12),
                                            Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                decoration: BoxDecoration(color: isOpen ? Colors.blue.withOpacity(0.1) : Colors.grey.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                                                child: Text(status, style: GoogleFonts.poppins(color: isOpen ? Colors.blue : Colors.grey, fontSize: 10, fontWeight: FontWeight.bold))
                                            )
                                          ]
                                      )
                                  )
                              )
                          ),
                        ),
                      ).animate().fade(duration: 400.ms, delay: (50 * index).ms).slideY(begin: 0.1, end: 0);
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