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

class HODDashboard extends StatefulWidget {
  const HODDashboard({super.key});
  @override
  State<HODDashboard> createState() => _HODDashboardState();
}

class _HODDashboardState extends State<HODDashboard> {
  int _selectedIndex = 0;
  String _hodName = "Loading...";
  String _hodDept = "";
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() { super.initState(); _fetchHODProfile(); }

  Future<void> _fetchHODProfile() async {
    if (currentUser != null) {
      DocumentSnapshot profile = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (profile.exists && mounted) { setState(() { _hodName = profile['name'] ?? 'HOD'; _hodDept = profile['department'] ?? 'General'; }); }
    }
  }

  void _showPostBroadcastDialog() {
    HapticFeedback.lightImpact();
    final _msgCtrl = TextEditingController(); bool _isSending = false;
    showDialog(context: context, barrierDismissible: false, builder: (context) => StatefulBuilder(builder: (context, setStateDialog) => AlertDialog(backgroundColor: Colors.white, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Row(children: [Icon(Icons.campaign, color: Colors.red.shade700), const SizedBox(width: 8), Text('New Broadcast', style: GoogleFonts.poppins(color: Colors.red.shade700, fontWeight: FontWeight.bold))]), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: _msgCtrl, maxLines: 4, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: "Write hospital-wide announcement...", labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), alignLabelWithHint: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.bold))), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: _isSending ? null : () async { if (_msgCtrl.text.isEmpty) return; setStateDialog(() => _isSending = true); await FirebaseFirestore.instance.collection('support_chats').doc('Hospital Announcements').collection('messages').add({'text': _msgCtrl.text.trim(), 'senderName': _hodName, 'timestamp': FieldValue.serverTimestamp()}); if (context.mounted) { Navigator.pop(context); _showAnimatedSuccess(context, 'Broadcast Live!'); } }, child: _isSending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white)) : Text('Post to All Portals', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)))])));
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      HODOverviewTab(hodName: _hodName, hodDept: _hodDept),
      HODPatientWorkspaceTab(hodName: _hodName, hodDept: _hodDept, currentUser: currentUser),
      HODDelegatePatientsTab(hodName: _hodName, currentUser: currentUser),
      HODStaffTab(hodDept: _hodDept),
      const DirectMessagesTab(),
      MaintenanceOversightTab(hodDept: _hodDept, hodName: _hodName),
      TrainingRecordsTab(staffName: _hodName, userRole: 'HOD', userDept: _hodDept),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)], begin: Alignment.topLeft, end: Alignment.bottomRight))),
        title: Text('HOD Portal', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white)),
        actions: [IconButton(icon: const Icon(Icons.campaign, color: Colors.white), tooltip: 'Post Broadcast', onPressed: _showPostBroadcastDialog), IconButton(icon: const Icon(Icons.logout, color: Colors.white), onPressed: () async { HapticFeedback.mediumImpact(); await FirebaseAuth.instance.signOut(); if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen())); })],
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
                        const GButton(icon: Icons.dashboard_outlined, text: 'Home'),
                        const GButton(icon: Icons.medical_services_outlined, text: 'Patients'),
                        const GButton(icon: Icons.assignment_ind_outlined, text: 'Delegate'),
                        const GButton(icon: Icons.people_outline, text: 'Staff'),
                        GButton(icon: Icons.chat_bubble_outline, text: 'Messages', leading: unreadCount > 0 ? Badge(backgroundColor: Colors.red, label: Text(unreadCount.toString(), style: const TextStyle(color: Colors.white)), child: Icon(Icons.chat_bubble_outline, color: _selectedIndex == 4 ? Colors.white : Colors.grey.shade600)) : null),
                        const GButton(icon: Icons.handyman_outlined, text: 'Maintenance'),
                        const GButton(icon: Icons.school_outlined, text: 'Training')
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

class HODOverviewTab extends StatefulWidget {
  final String hodName;
  final String hodDept;
  const HODOverviewTab({super.key, required this.hodName, required this.hodDept});
  @override
  State<HODOverviewTab> createState() => _HODOverviewTabState();
}

class _HODOverviewTabState extends State<HODOverviewTab> {
  int _staffCount = 0; int _complaintCount = 0; bool _isLoading = true;

  @override
  void initState() { super.initState(); _fetchDeptMetrics(); }

  @override
  void didUpdateWidget(covariant HODOverviewTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hodDept != widget.hodDept) _fetchDeptMetrics();
  }

  Future<void> _fetchDeptMetrics() async {
    if (widget.hodDept.isEmpty) return;
    try {
      final staffSnap = await FirebaseFirestore.instance.collection('staff').where('department', isEqualTo: widget.hodDept).get();
      final complaintSnap = await FirebaseFirestore.instance.collection('complaints').where('department', isEqualTo: widget.hodDept).where('status', isEqualTo: 'Pending').get();
      if (mounted) setState(() { _staffCount = staffSnap.docs.length; _complaintCount = complaintSnap.docs.length; _isLoading = false; });
    } catch (e) { if (mounted) setState(() => _isLoading = false); }
  }

  void _showEmptyBedDialog(String bedNumber) {
    HapticFeedback.selectionClick();
    final nameCtrl = TextEditingController(); final condCtrl = TextEditingController(); bool isAdmitting = false;
    showDialog(context: context, barrierDismissible: false, builder: (context) => StatefulBuilder(builder: (context, setStateDialog) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Text('Quick Admit: Bed $bedNumber', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: nameCtrl, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Patient Full Name', prefixIcon: const Icon(Icons.person), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 12), TextField(controller: condCtrl, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Condition (e.g. Stable)', prefixIcon: const Icon(Icons.favorite), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey))), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: isAdmitting ? null : () async { if (nameCtrl.text.isEmpty) return; setStateDialog(() => isAdmitting = true); await FirebaseFirestore.instance.collection('patients').add({'name': nameCtrl.text.trim(), 'bedNumber': bedNumber, 'condition': condCtrl.text.trim().isEmpty ? 'Stable' : condCtrl.text.trim(), 'assignedDoctorId': FirebaseAuth.instance.currentUser!.uid, 'department': widget.hodDept, 'status': 'Active', 'admittedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Quick Admission', 'details': 'Admitted ${nameCtrl.text.trim()} directly to Bed $bedNumber', 'performedBy': widget.hodName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (context.mounted) { Navigator.pop(context); _showAnimatedSuccess(context, 'Patient Admitted!', color: Colors.green); } }, child: isAdmitting ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text('Admit Patient', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)))])));
  }

  void _showOccupiedBedDialog(String docId, Map<String, dynamic> data) {
    HapticFeedback.selectionClick();
    String patientName = data['name'] ?? 'Unknown'; String condition = data['condition'] ?? 'Stable'; String bedNumber = data['bedNumber'] ?? '';
    showDialog(context: context, builder: (context) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Row(children: [const Icon(Icons.bed, color: Color(0xFF1B3B6F)), const SizedBox(width: 8), Text('Bed $bedNumber', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F)))]), content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Patient: $patientName', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600)), const SizedBox(height: 8), Text('Condition: $condition', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade700))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('Close', style: GoogleFonts.poppins(color: Colors.grey))), ElevatedButton.icon(icon: const Icon(Icons.exit_to_app, size: 18), style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), onPressed: () async { Navigator.pop(context); HapticFeedback.heavyImpact(); await FirebaseFirestore.instance.collection('patients').doc(docId).update({'status': 'Discharged', 'bedNumber': '', 'dischargedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Quick Discharge', 'details': 'Officially discharged $patientName from the ward map.', 'performedBy': widget.hodName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (mounted) _showAnimatedSuccess(context, '$patientName Discharged!', color: Colors.teal, icon: Icons.check_circle); }, label: Text('Quick Discharge', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold)))]));
  }

  void _showWardMap(BuildContext context) {
    HapticFeedback.lightImpact();

    List<String> zones = ['Ward A', 'Ward B', 'ICU', 'Private'];
    String selectedZone = 'Ward A';

    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => StatefulBuilder(
            builder: (context, setSheetState) {

              int bedCount = 21;
              if (selectedZone == 'ICU') bedCount = 8;
              if (selectedZone == 'Private') bedCount = 5;

              return Container(
                  height: MediaQuery.of(context).size.height * 0.85,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: const BoxDecoration(
                      color: Color(0xFFF4F7F6),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24))
                  ),
                  child: Column(
                      children: [
                        Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12.0),
                            child: Container(width: 50, height: 6, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))
                        ),
                        Align(alignment: Alignment.centerLeft, child: Text('${widget.hodDept} Ward Map', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F)))),

                        const SizedBox(height: 16),

                        SizedBox(
                          height: 40,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: zones.length,
                            itemBuilder: (context, index) {
                              bool isSelected = selectedZone == zones[index];
                              return Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: ChoiceChip(
                                  label: Text(zones[index], style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: isSelected ? Colors.white : Colors.grey.shade700)),
                                  selected: isSelected,
                                  selectedColor: const Color(0xFF1B3B6F),
                                  backgroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  onSelected: (bool selected) {
                                    if (selected) {
                                      HapticFeedback.selectionClick();
                                      setSheetState(() => selectedZone = zones[index]);
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 16),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [_buildLegendItem(Colors.green, 'Empty'), _buildLegendItem(const Color(0xFF1B3B6F), 'Occupied'), _buildLegendItem(Colors.redAccent, 'Critical')]),
                        const SizedBox(height: 16),

                        Expanded(
                            child: StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance.collection('patients').where('department', isEqualTo: widget.hodDept).where('status', isEqualTo: 'Active').snapshots(),
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

                                  Map<String, Map<String, dynamic>> occupiedBeds = {};
                                  if (snapshot.hasData) {
                                    for (var doc in snapshot.data!.docs) {
                                      var data = doc.data() as Map<String, dynamic>;
                                      data['docId'] = doc.id;
                                      String bed = data['bedNumber'] ?? '';
                                      if (bed.isNotEmpty) occupiedBeds[bed] = data;
                                    }
                                  }

                                  return GridView.builder(
                                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 3,
                                          crossAxisSpacing: 12,
                                          mainAxisSpacing: 12,
                                          childAspectRatio: 0.85
                                      ),
                                      itemCount: bedCount,
                                      itemBuilder: (context, index) {
                                        String zonePrefix = selectedZone == 'Private' ? 'P' : selectedZone.split(' ').last;
                                        String bedNumber = '$zonePrefix-${index + 1}';

                                        bool isOccupied = occupiedBeds.containsKey(bedNumber);
                                        Map<String, dynamic>? patientData = occupiedBeds[bedNumber];

                                        Color bedColor = Colors.white;
                                        Color borderColor = Colors.green;
                                        String statusText = 'Empty';
                                        bool isCritical = false;

                                        if (isOccupied) {
                                          String condition = (patientData!['condition'] ?? '').toLowerCase();
                                          if (condition.contains('critical') || condition.contains('severe')) {
                                            borderColor = Colors.redAccent;
                                            bedColor = Colors.red.shade50;
                                            isCritical = true;
                                          } else {
                                            borderColor = const Color(0xFF1B3B6F);
                                            bedColor = Colors.blue.shade50;
                                          }
                                          statusText = patientData['name']?.split(' ')[0] ?? 'Occupied';
                                        }

                                        return InkWell(
                                            borderRadius: BorderRadius.circular(16),
                                            onTap: () {
                                              if (isOccupied) {
                                                _showOccupiedBedDialog(patientData!['docId'], patientData);
                                              } else {
                                                _showEmptyBedDialog(bedNumber);
                                              }
                                            },
                                            child: Container(
                                                decoration: BoxDecoration(
                                                    color: bedColor,
                                                    borderRadius: BorderRadius.circular(16),
                                                    border: Border.all(color: borderColor, width: isCritical ? 2.5 : 1.5),
                                                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))]
                                                ),
                                                child: Column(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      isOccupied
                                                          ? CircleAvatar(
                                                        backgroundColor: borderColor.withOpacity(0.15),
                                                        radius: 18,
                                                        child: Text(
                                                            (patientData!['name'] ?? 'U')[0].toUpperCase(),
                                                            style: GoogleFonts.poppins(color: borderColor, fontWeight: FontWeight.bold, fontSize: 16)
                                                        ),
                                                      )
                                                          : const Icon(Icons.add_circle_outline, color: Colors.green, size: 32),

                                                      const SizedBox(height: 10),

                                                      Text(bedNumber, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14, color: borderColor)),

                                                      Padding(
                                                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                                                          child: Row(
                                                            mainAxisAlignment: MainAxisAlignment.center,
                                                            children: [
                                                              if (isCritical) ...[
                                                                const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 12),
                                                                const SizedBox(width: 2),
                                                              ],
                                                              Flexible(
                                                                child: Text(
                                                                    isOccupied ? statusText : 'Tap to Admit',
                                                                    overflow: TextOverflow.ellipsis,
                                                                    style: GoogleFonts.poppins(
                                                                        fontSize: 11,
                                                                        color: isOccupied ? Colors.black87 : Colors.green.shade700,
                                                                        fontWeight: isOccupied ? FontWeight.w600 : FontWeight.normal
                                                                    )
                                                                ),
                                                              ),
                                                            ],
                                                          )
                                                      )
                                                    ]
                                                )
                                            )
                                        ).animate().scale(delay: (20 * index).ms, duration: 300.ms, curve: Curves.easeOutBack);
                                      }
                                  );
                                }
                            )
                        )
                      ]
                  )
              );
            }
        )
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(children: [Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 6), Text(label, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600))]);
  }

  void _showDetailsSheet(String title, Query query, Widget Function(Map<String, dynamic>) buildRow) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (context) => Container(height: MediaQuery.of(context).size.height * 0.75, decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(24))), child: Column(children: [Padding(padding: const EdgeInsets.symmetric(vertical: 12.0), child: Container(width: 50, height: 6, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))), Padding(padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0), child: Align(alignment: Alignment.centerLeft, child: Text(title, style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))))), const Divider(), Expanded(child: StreamBuilder<QuerySnapshot>(stream: query.snapshots(), builder: (context, snapshot) { if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator()); if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No records found.', style: GoogleFonts.poppins(color: Colors.grey))); return ListView.builder(padding: const EdgeInsets.all(16), itemCount: snapshot.data!.docs.length, itemBuilder: (context, index) { var data = snapshot.data!.docs[index].data() as Map<String, dynamic>; return buildRow(data).animate().fade(duration: 300.ms, delay: (50 * index).ms).slideX(begin: 0.1, end: 0); }); }))])));
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('support_chats').doc('Hospital Announcements').collection('messages').orderBy('timestamp', descending: true).limit(1).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const SizedBox.shrink();
              var latestMsg = snapshot.data!.docs.first.data() as Map<String, dynamic>; String text = latestMsg['text'] ?? ''; String sender = latestMsg['senderName'] ?? 'Admin'; String time = latestMsg['manualTime'] ?? '';
              return Container(margin: const EdgeInsets.only(bottom: 24), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]), child: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.shade100, shape: BoxShape.circle), child: Icon(Icons.campaign, color: Colors.red.shade700, size: 28)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('HOSPITAL BROADCAST', style: GoogleFonts.poppins(color: Colors.red.shade800, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)), Text(time, style: GoogleFonts.poppins(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 10))]), const SizedBox(height: 4), Text(text, style: GoogleFonts.poppins(color: Colors.red.shade900, fontSize: 14, fontWeight: FontWeight.w500)), const SizedBox(height: 6), Text('Posted by: $sender', style: GoogleFonts.poppins(color: Colors.red.shade400, fontSize: 11, fontStyle: FontStyle.italic))]))])).animate().fade(duration: 600.ms).slideY(begin: -0.2, end: 0, curve: Curves.easeOutBack);
            },
          ),

          Text('Welcome, ${widget.hodName}', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('Head of ${widget.hodDept}', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 30),

          // --- THE WARD MAP BUTTON IS HERE ---
          SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: const Icon(Icons.grid_view), label: Text('Open Live Ward Map', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 4), onPressed: () => _showWardMap(context))).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
          const SizedBox(height: 32),

          Text('Department Metrics', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), const SizedBox(height: 16),
          Row(children: [Expanded(child: _buildMetricCard('Dept Staff', _isLoading ? '...' : _staffCount.toString(), Icons.badge, Colors.blue, onTap: () => _showDetailsSheet('${widget.hodDept} Staff', FirebaseFirestore.instance.collection('staff').where('department', isEqualTo: widget.hodDept), (data) => Card(margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: CircleAvatar(backgroundColor: Colors.blue.withOpacity(0.2), child: Text((data['name'] ?? 'U')[0], style: GoogleFonts.poppins(color: Colors.blue, fontWeight: FontWeight.bold))), title: Text(data['name'] ?? 'Unknown', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)), subtitle: Text('${data['role']}', style: GoogleFonts.poppins(color: Colors.grey))))))), const SizedBox(width: 16), Expanded(child: _buildMetricCard('Action Needed', _isLoading ? '...' : _complaintCount.toString(), Icons.warning_amber_rounded, Colors.orange, onTap: () => _showDetailsSheet('Pending Issues', FirebaseFirestore.instance.collection('complaints').where('department', isEqualTo: widget.hodDept).where('status', isEqualTo: 'Pending'), (data) => Card(margin: const EdgeInsets.only(bottom: 12), child: ListTile(leading: CircleAvatar(backgroundColor: Colors.orange.shade100, child: const Icon(Icons.report_problem, color: Colors.orange)), title: Text(data['title'] ?? 'No Title', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)), subtitle: Text('By: ${data['submittedBy']}', style: GoogleFonts.poppins(color: Colors.grey)))))))]).animate().fade(duration: 400.ms).slideY(begin: 0.1, end: 0),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, {VoidCallback? onTap}) {
    return Material(color: Colors.transparent, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))], border: Border.all(color: color.withOpacity(0.2), width: 1.5)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Icon(icon, color: color, size: 32), if (onTap != null) Icon(Icons.open_in_new, color: Colors.grey.shade400, size: 16)]), const SizedBox(height: 16), Text(value, style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: color)), const SizedBox(height: 4), Text(title, style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w600))]))));
  }
}

class HODPatientWorkspaceTab extends StatefulWidget {
  final String hodName;
  final String hodDept;
  final User? currentUser;

  const HODPatientWorkspaceTab({super.key, required this.hodName, required this.hodDept, required this.currentUser});
  @override
  State<HODPatientWorkspaceTab> createState() => _HODPatientWorkspaceTabState();
}

class _HODPatientWorkspaceTabState extends State<HODPatientWorkspaceTab> {
  final _patientNameController = TextEditingController(); final _patientBedController = TextEditingController(); final _patientConditionController = TextEditingController(); bool _isAddingPatient = false;

  Color _getConditionColor(String condition) { String lower = condition.toLowerCase(); if (lower.contains('critical') || lower.contains('severe')) return Colors.redAccent; if (lower.contains('stable') || lower.contains('good')) return Colors.green; if (lower.contains('review') || lower.contains('pending') || lower.contains('observe')) return Colors.orange; return const Color(0xFF1B3B6F); }

  Future<void> _addNewPatient() async {
    if (_patientNameController.text.isEmpty || _patientBedController.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name and Bed Number are required!'), backgroundColor: Colors.red)); return; }
    setState(() => _isAddingPatient = true);
    try { await FirebaseFirestore.instance.collection('patients').add({'name': _patientNameController.text.trim(), 'bedNumber': _patientBedController.text.trim(), 'condition': _patientConditionController.text.trim().isEmpty ? 'Stable' : _patientConditionController.text.trim(), 'assignedDoctorId': widget.currentUser!.uid, 'department': widget.hodDept, 'status': 'Active', 'admittedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Admitted New Patient', 'details': 'Admitted ${_patientNameController.text.trim()} to Bed ${_patientBedController.text.trim()}', 'performedBy': widget.hodName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (mounted) { Navigator.pop(context); HapticFeedback.heavyImpact(); _showAnimatedSuccess(context, 'Patient Admitted Successfully!', color: Colors.green, icon: Icons.check_circle); _patientNameController.clear(); _patientBedController.clear(); _patientConditionController.clear(); } } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isAddingPatient = false); }
  }

  Future<void> _dischargePatient(String docId, String patientName) async {
    HapticFeedback.heavyImpact(); await FirebaseFirestore.instance.collection('patients').doc(docId).update({'status': 'Discharged', 'bedNumber': '', 'dischargedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Patient Discharged', 'details': 'Officially discharged $patientName from the ward.', 'performedBy': widget.hodName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (mounted) _showAnimatedSuccess(context, '$patientName Discharged!', color: Colors.teal, icon: Icons.exit_to_app);
  }

  void _showAddPatientDialog() {
    HapticFeedback.lightImpact();
    showDialog(context: context, barrierDismissible: false, builder: (context) => AlertDialog(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), title: Text('Admit New Patient', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontWeight: FontWeight.bold)), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: _patientNameController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Patient Full Name', prefixIcon: const Icon(Icons.person), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 12), TextField(controller: _patientBedController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Bed Number (e.g. ICU-3)', prefixIcon: const Icon(Icons.bed), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 12), TextField(controller: _patientConditionController, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: 'Condition (e.g., Stable, Critical)', prefixIcon: const Icon(Icons.favorite), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))])), actions: [TextButton(onPressed: () { _patientNameController.clear(); _patientBedController.clear(); _patientConditionController.clear(); Navigator.pop(context); }, child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey))), ElevatedButton(onPressed: _isAddingPatient ? null : _addNewPatient, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: _isAddingPatient ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text('Save Patient', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)))]));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, floatingActionButton: FloatingActionButton.extended(onPressed: _showAddPatientDialog, backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, icon: const Icon(Icons.person_add), label: Text('Add Patient', style: GoogleFonts.poppins(fontWeight: FontWeight.w600))),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20), Text('My Assigned Patients', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Swipe right to officially discharge', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)), const SizedBox(height: 24),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('patients').where('assignedDoctorId', isEqualTo: widget.currentUser?.uid).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  var activePatients = []; if (snapshot.hasData) activePatients = snapshot.data!.docs.where((doc) => (doc.data() as Map<String, dynamic>)['status'] != 'Discharged').toList();
                  if (activePatients.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.person_off, size: 64, color: Colors.grey.shade300), const SizedBox(height: 16), Text('You have no active patients.', style: GoogleFonts.poppins(color: Colors.grey.shade500))]));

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
                              contentPadding: const EdgeInsets.all(12), leading: CircleAvatar(backgroundColor: Colors.primaries[(patientData['name'] ?? 'A').length % Colors.primaries.length].withOpacity(0.2), child: Text((patientData['name'] ?? 'U').substring(0, 1).toUpperCase(), style: GoogleFonts.poppins(color: Colors.primaries[(patientData['name'] ?? 'A').length % Colors.primaries.length], fontWeight: FontWeight.bold, fontSize: 18))),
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

class HODDelegatePatientsTab extends StatefulWidget {
  final String hodName;
  final User? currentUser;
  const HODDelegatePatientsTab({super.key, required this.hodName, required this.currentUser});
  @override
  State<HODDelegatePatientsTab> createState() => _HODDelegatePatientsTabState();
}

class _HODDelegatePatientsTabState extends State<HODDelegatePatientsTab> {
  String? _selectedPatientId; String? _selectedPatientName; String? _selectedTargetRole; String? _selectedStaffId; String? _selectedStaffName; final _instructionsController = TextEditingController(); bool _isAssigning = false;

  Future<void> _assignPatient() async {
    if (_selectedPatientId == null || _selectedStaffId == null || _instructionsController.text.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please complete all fields.'), backgroundColor: Colors.red)); return; }
    setState(() => _isAssigning = true);
    try { await FirebaseFirestore.instance.collection('assignments').add({'doctorId': widget.currentUser!.uid, 'doctorName': widget.hodName, 'patientId': _selectedPatientId, 'patientName': _selectedPatientName, 'staffId': _selectedStaffId, 'staffName': _selectedStaffName, 'staffRole': _selectedTargetRole, 'instructions': _instructionsController.text.trim(), 'status': 'Active', 'assignedAt': FieldValue.serverTimestamp()}); await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Delegated Task', 'details': 'Assigned $_selectedPatientName to $_selectedStaffName ($_selectedTargetRole)', 'performedBy': widget.hodName, 'category': 'clinical', 'timestamp': FieldValue.serverTimestamp()}); if (mounted) { HapticFeedback.heavyImpact(); _showAnimatedSuccess(context, 'Task Delegated Successfully!', color: Colors.green, icon: Icons.check_circle); setState(() { _selectedPatientId = null; _selectedPatientName = null; _selectedTargetRole = null; _selectedStaffId = null; _selectedStaffName = null; _instructionsController.clear(); }); } } catch (e) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red)); } finally { if (mounted) setState(() => _isAssigning = false); }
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
                StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('patients').where('assignedDoctorId', isEqualTo: widget.currentUser?.uid).snapshots(), builder: (context, snapshot) { List<DropdownMenuItem<String>> patientItems = []; if (snapshot.hasData) { var activePatients = snapshot.data!.docs.where((doc) => (doc.data() as Map)['status'] != 'Discharged').toList(); for (var doc in activePatients) patientItems.add(DropdownMenuItem(value: doc.id, child: Text(doc['name'] ?? 'Unknown', style: GoogleFonts.poppins()))); } return DropdownButtonFormField<String>(value: _selectedPatientId, hint: Text('1. Select Your Patient', style: GoogleFonts.poppins()), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.person)), items: patientItems, onChanged: (val) { setState(() { _selectedPatientId = val; _selectedPatientName = snapshot.data!.docs.firstWhere((doc) => doc.id == val)['name']; }); }); }), const SizedBox(height: 16),
                DropdownButtonFormField<String>(value: _selectedTargetRole, hint: Text('2. Select Staff Role', style: GoogleFonts.poppins()), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.work_outline)), items: [DropdownMenuItem(value: 'Medical Officer', child: Text('Medical Officer (MO)', style: GoogleFonts.poppins())), DropdownMenuItem(value: 'Nurse', child: Text('Nurse', style: GoogleFonts.poppins()))], onChanged: (val) { setState(() { _selectedTargetRole = val; _selectedStaffId = null; _selectedStaffName = null; }); }), const SizedBox(height: 16),
                if (_selectedTargetRole != null) ...[StreamBuilder<QuerySnapshot>(stream: FirebaseFirestore.instance.collection('staff').where('role', isEqualTo: _selectedTargetRole).snapshots(), builder: (context, snapshot) { if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator()); List<DropdownMenuItem<String>> staffItems = []; if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) { for (var doc in snapshot.data!.docs) staffItems.add(DropdownMenuItem(value: doc.id, child: Text(doc['name'] ?? 'Unknown', style: GoogleFonts.poppins()))); } else { return Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text('No staff found for this role.', style: GoogleFonts.poppins(color: Colors.red))); } return DropdownButtonFormField<String>(value: _selectedStaffId, hint: Text('3. Select $_selectedTargetRole', style: GoogleFonts.poppins()), decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.badge)), items: staffItems, onChanged: (val) { setState(() { _selectedStaffId = val; _selectedStaffName = snapshot.data!.docs.firstWhere((doc) => doc.id == val)['name']; }); }); }), const SizedBox(height: 16)],
                TextField(controller: _instructionsController, maxLines: 3, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: '4. Task / Instructions', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))), const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: ElevatedButton.icon(icon: _isAssigning ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.send), onPressed: _isAssigning ? null : _assignPatient, label: Text(_isAssigning ? 'Assigning...' : 'Assign Patient to Staff', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))))),
              ],
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
        ],
      ),
    );
  }
}

class HODStaffTab extends StatefulWidget {
  final String hodDept;
  const HODStaffTab({super.key, required this.hodDept});
  @override
  State<HODStaffTab> createState() => _HODStaffTabState();
}

class _HODStaffTabState extends State<HODStaffTab> {
  bool _showGlobalRoster = false;
  @override
  Widget build(BuildContext context) {
    if (widget.hodDept.isEmpty) return const Center(child: CircularProgressIndicator());
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Staff Roster', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text(_showGlobalRoster ? 'All Hospital Personnel' : '${widget.hodDept} Personnel', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey))]), Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade300)), child: IconButton(icon: Icon(_showGlobalRoster ? Icons.public : Icons.domain, color: const Color(0xFF1B3B6F)), tooltip: 'Toggle Global View', onPressed: () { HapticFeedback.selectionClick(); setState(() => _showGlobalRoster = !_showGlobalRoster); }))]), const SizedBox(height: 24),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _showGlobalRoster ? FirebaseFirestore.instance.collection('staff').where('isActive', isEqualTo: true).snapshots() : FirebaseFirestore.instance.collection('staff').where('department', isEqualTo: widget.hodDept).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No staff found.', style: GoogleFonts.poppins(color: Colors.grey)));
                final staffList = snapshot.data!.docs;
                return ListView.builder(
                  itemCount: staffList.length,
                  itemBuilder: (context, index) {
                    var staff = staffList[index].data() as Map<String, dynamic>; bool isActive = staff['isActive'] ?? true;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]),
                      child: ListTile(contentPadding: const EdgeInsets.all(12), leading: CircleAvatar(backgroundColor: Colors.primaries[(staff['name'] ?? 'A').length % Colors.primaries.length].withOpacity(0.2), child: Text((staff['name'] ?? 'U')[0].toUpperCase(), style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.primaries[(staff['name'] ?? 'A').length % Colors.primaries.length]))), title: Text(staff['name'] ?? 'Unknown', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)), subtitle: Text('${staff['role']}${_showGlobalRoster ? ' • ${staff['department']}' : ''}', style: GoogleFonts.poppins(color: Colors.grey.shade600)), trailing: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: isActive ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Text(isActive ? 'Active' : 'Offline', style: GoogleFonts.poppins(color: isActive ? Colors.green : Colors.red, fontSize: 12, fontWeight: FontWeight.bold)))),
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

class MaintenanceOversightTab extends StatefulWidget {
  final String hodDept;
  final String hodName;
  const MaintenanceOversightTab({super.key, required this.hodDept, required this.hodName});
  @override
  State<MaintenanceOversightTab> createState() => _MaintenanceOversightTabState();
}

class _MaintenanceOversightTabState extends State<MaintenanceOversightTab> {
  bool _showGlobalTickets = false;

  final _issueTitleController = TextEditingController();
  final _issueDescController = TextEditingController();
  bool _isSubmittingIssue = false;

  String _selectedPriority = 'Normal';
  String _selectedCategory = 'General';

  final List<String> _priorities = ['Critical', 'High', 'Normal'];
  final List<String> _categories = ['IT', 'Electrical', 'Plumbing', 'HVAC', 'Biomedical', 'General'];

  Future<void> _updateTicketStatus(BuildContext context, String docId, String newStatus, Color color, IconData icon, String ticketTitle) async {
    HapticFeedback.heavyImpact();
    await FirebaseFirestore.instance.collection('complaints').doc(docId).update({'status': newStatus});
    await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Issue Status Updated', 'details': 'Marked "$ticketTitle" as $newStatus.', 'performedBy': widget.hodName, 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
    if (context.mounted) _showAnimatedSuccess(context, 'Marked as $newStatus', color: color, icon: icon);
  }

  Color _getStatusColor(String status) { if (status == 'Resolved') return Colors.green; if (status == 'In Progress') return Colors.blue; return Colors.orange; }
  IconData _getStatusIcon(String status) { if (status == 'Resolved') return Icons.check_circle; if (status == 'In Progress') return Icons.engineering; return Icons.warning_amber_rounded; }

  // --- THE CATEGORY ICONS AND PRIORITY COLORS ARE HERE ---
  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'IT': return Icons.computer;
      case 'Electrical': return Icons.electrical_services;
      case 'Plumbing': return Icons.plumbing;
      case 'HVAC': return Icons.air;
      case 'Biomedical': return Icons.monitor_heart;
      default: return Icons.build;
    }
  }

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'Critical': return Colors.red;
      case 'High': return Colors.orange;
      default: return Colors.green;
    }
  }

  void _showReportIssueDialog() {
    HapticFeedback.lightImpact();
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) => StatefulBuilder(
            builder: (BuildContext stateContext, StateSetter setStateDialog) => AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                title: Text('Assign Maintenance Task', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontWeight: FontWeight.bold)),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                          controller: _issueTitleController,
                          style: GoogleFonts.poppins(color: Colors.black),
                          decoration: InputDecoration(labelText: 'Task / Issue Title (e.g. AC broken)', prefixIcon: const Icon(Icons.build, color: Colors.grey), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50)
                      ),
                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        decoration: InputDecoration(labelText: 'Category', prefixIcon: const Icon(Icons.category, color: Colors.grey), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50),
                        items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: GoogleFonts.poppins(color: Colors.black)))).toList(),
                        onChanged: (val) => setStateDialog(() => _selectedCategory = val!),
                      ),
                      const SizedBox(height: 12),

                      DropdownButtonFormField<String>(
                        value: _selectedPriority,
                        decoration: InputDecoration(labelText: 'Priority Level', prefixIcon: const Icon(Icons.flag, color: Colors.grey), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50),
                        items: _priorities.map((p) => DropdownMenuItem(value: p, child: Text(p, style: GoogleFonts.poppins(color: Colors.black)))).toList(),
                        onChanged: (val) => setStateDialog(() => _selectedPriority = val!),
                      ),
                      const SizedBox(height: 12),

                      TextField(
                          controller: _issueDescController,
                          maxLines: 3,
                          style: GoogleFonts.poppins(color: Colors.black),
                          decoration: InputDecoration(labelText: 'Details / Location in Ward', alignLabelWithHint: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50)
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                      onPressed: () {
                        _issueTitleController.clear();
                        _issueDescController.clear();
                        _selectedPriority = 'Normal';
                        _selectedCategory = 'General';
                        Navigator.of(dialogContext).pop();
                      },
                      child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.bold))
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    onPressed: _isSubmittingIssue ? null : () async {
                      if (_issueTitleController.text.trim().isEmpty) return;

                      setStateDialog(() => _isSubmittingIssue = true);

                      try {
                        await FirebaseFirestore.instance.collection('complaints').add({
                          'title': _issueTitleController.text.trim(),
                          'description': _issueDescController.text.trim(),
                          'department': widget.hodDept,
                          'submittedBy': widget.hodName,
                          'status': 'Pending',
                          'priority': _selectedPriority,
                          'category': _selectedCategory,
                          'timestamp': FieldValue.serverTimestamp(),
                        });

                        await FirebaseFirestore.instance.collection('activity_logs').add({
                          'action': 'Maintenance Task Assigned',
                          'details': 'Reported "${_issueTitleController.text.trim()}" for ${widget.hodDept} [$_selectedPriority]',
                          'performedBy': widget.hodName,
                          'category': 'system',
                          'timestamp': FieldValue.serverTimestamp()
                        });

                        if (dialogContext.mounted) {
                          Navigator.of(dialogContext).pop();
                          _showAnimatedSuccess(context, 'Task Assigned to Maintenance!');
                          _issueTitleController.clear();
                          _issueDescController.clear();
                          _selectedPriority = 'Normal';
                          _selectedCategory = 'General';
                        }
                      } catch (e) {
                        print("Firebase Error: $e");
                      } finally {
                        if (stateContext.mounted) {
                          setStateDialog(() => _isSubmittingIssue = false);
                        }
                      }
                    },
                    child: _isSubmittingIssue ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : Text('Assign Task', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  )
                ]
            )
        )
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hodDept.isEmpty) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showReportIssueDialog,
        backgroundColor: const Color(0xFF1B3B6F),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_task),
        label: Text('Assign Task', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20), Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, crossAxisAlignment: CrossAxisAlignment.end, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Maintenance', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text(_showGlobalTickets ? 'Global Hospital Issues' : 'Issues in ${widget.hodDept}', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey))]), Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade300)), child: IconButton(icon: Icon(_showGlobalTickets ? Icons.public : Icons.domain, color: const Color(0xFF1B3B6F)), tooltip: 'Toggle Global View', onPressed: () { HapticFeedback.selectionClick(); setState(() => _showGlobalTickets = !_showGlobalTickets); }))]), const SizedBox(height: 24),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _showGlobalTickets ? FirebaseFirestore.instance.collection('complaints').snapshots() : FirebaseFirestore.instance.collection('complaints').where('department', isEqualTo: widget.hodDept).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.check_circle_outline, size: 64, color: Colors.green), const SizedBox(height: 16), Text('No issues to display!', style: GoogleFonts.poppins(color: Colors.grey.shade600))]));

                  final complaints = snapshot.data!.docs.toList();
                  int pending = 0; int inProgress = 0; int resolved = 0;
                  for(var doc in complaints) { String stat = (doc.data() as Map<String, dynamic>)['status'] ?? ''; if (stat == 'Pending') pending++; else if (stat == 'In Progress') inProgress++; else resolved++; }

                  // Sorting Priorities
                  complaints.sort((a, b) {
                    Map<String, dynamic> dataA = a.data() as Map<String, dynamic>;
                    Map<String, dynamic> dataB = b.data() as Map<String, dynamic>;

                    String priorityA = dataA['priority'] ?? 'Normal';
                    String priorityB = dataB['priority'] ?? 'Normal';
                    int getPriorityRank(String p) {
                      if (p == 'Critical') return 1;
                      if (p == 'High') return 2;
                      return 3;
                    }
                    int priorityCompare = getPriorityRank(priorityA).compareTo(getPriorityRank(priorityB));
                    if (priorityCompare != 0) return priorityCompare;

                    String statusA = dataA['status']?.toString() ?? 'Pending';
                    String statusB = dataB['status']?.toString() ?? 'Pending';
                    int getRank(String s) {
                      if (s == 'Pending') return 1;
                      if (s == 'In Progress') return 2;
                      return 3;
                    }
                    int rankCompare = getRank(statusA).compareTo(getRank(statusB));
                    if (rankCompare != 0) return rankCompare;

                    Timestamp? tA = dataA['timestamp'] is Timestamp ? dataA['timestamp'] : null;
                    Timestamp? tB = dataB['timestamp'] is Timestamp ? dataB['timestamp'] : null;
                    if (tA == null && tB == null) return 0;
                    if (tA == null) return -1;
                    if (tB == null) return 1;
                    return tB.compareTo(tA);
                  });

                  return Column(
                    children: [
                      Row(children: [_buildMiniMetric('Pending', pending.toString(), Colors.orange), const SizedBox(width: 12), _buildMiniMetric('Active', inProgress.toString(), Colors.blue), const SizedBox(width: 12), _buildMiniMetric('Done', resolved.toString(), Colors.green)]), const SizedBox(height: 20),
                      Expanded(
                        child: ListView.builder(
                          itemCount: complaints.length,
                          itemBuilder: (context, index) {
                            var doc = complaints[index];
                            var data = doc.data() as Map<String, dynamic>;

                            String status = data['status'] ?? 'Pending';
                            String title = data['title'] ?? 'Issue';
                            String category = data['category'] ?? 'General';
                            String priority = data['priority'] ?? 'Normal';

                            Color statusColor = _getStatusColor(status);
                            IconData categoryIcon = _getCategoryIcon(category);
                            Color priorityColor = _getPriorityColor(priority);

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: Slidable(
                                startActionPane: ActionPane(motion: const StretchMotion(), children: [SlidableAction(onPressed: (context) => _updateTicketStatus(context, doc.id, 'In Progress', Colors.blue, Icons.engineering, title), backgroundColor: Colors.blue, foregroundColor: Colors.white, icon: Icons.engineering, label: 'In Progress', borderRadius: BorderRadius.circular(16))]),
                                endActionPane: ActionPane(motion: const StretchMotion(), children: [SlidableAction(onPressed: (context) => _updateTicketStatus(context, doc.id, 'Resolved', Colors.green, Icons.check_circle, title), backgroundColor: Colors.green, foregroundColor: Colors.white, icon: Icons.check_circle, label: 'Resolve', borderRadius: BorderRadius.circular(16)), SlidableAction(onPressed: (context) => _updateTicketStatus(context, doc.id, 'Pending', Colors.orange, Icons.pause_circle_filled, title), backgroundColor: Colors.orange, foregroundColor: Colors.white, icon: Icons.pause_circle_filled, label: 'Pending', borderRadius: BorderRadius.circular(16))]),
                                child: Container(
                                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: statusColor.withOpacity(0.3), width: 1.5), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]),
                                    child: ListTile(
                                        contentPadding: const EdgeInsets.all(16),
                                        leading: CircleAvatar(
                                            backgroundColor: statusColor.withOpacity(0.15),
                                            child: Icon(categoryIcon, color: statusColor)
                                        ),
                                        title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
                                        subtitle: Padding(
                                            padding: const EdgeInsets.only(top: 8.0),
                                            child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(data['description'] ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 13)),
                                                  const SizedBox(height: 12),
                                                  Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Text('Zone: ${data['department']} • By: ${data['submittedBy']}', style: GoogleFonts.poppins(color: Colors.grey.shade500, fontSize: 11)),
                                                        Row(
                                                          children: [
                                                            if (priority != 'Normal') ...[
                                                              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: priorityColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text(priority, style: GoogleFonts.poppins(color: priorityColor, fontSize: 10, fontWeight: FontWeight.bold))),
                                                              const SizedBox(width: 6),
                                                            ],
                                                            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Text(status, style: GoogleFonts.poppins(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold))),
                                                          ],
                                                        )
                                                      ]
                                                  )
                                                ]
                                            )
                                        )
                                    )
                                ),
                              ),
                            ).animate().fade(duration: 400.ms, delay: (50 * index).ms).slideY(begin: 0.1, end: 0);
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniMetric(String label, String value, Color color) {
    return Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.5))), child: Column(children: [Text(value, style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: color)), Text(label, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: color.withOpacity(0.8)))])));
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