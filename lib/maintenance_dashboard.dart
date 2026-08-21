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

class MaintenanceDashboard extends StatefulWidget {
  const MaintenanceDashboard({super.key});
  @override
  State<MaintenanceDashboard> createState() => _MaintenanceDashboardState();
}

class _MaintenanceDashboardState extends State<MaintenanceDashboard> {
  int _selectedIndex = 0;
  String _staffName = "Loading...";
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() { super.initState(); _fetchProfile(); }

  Future<void> _fetchProfile() async {
    if (currentUser != null) {
      DocumentSnapshot profile = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (profile.exists && mounted) setState(() => _staffName = profile['name'] ?? 'Facility Manager');
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      MaintenanceTicketsTab(staffName: _staffName),
      EquipmentStatusTab(staffName: _staffName),
      const DirectMessagesTab(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0,
        flexibleSpace: Container(decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)], begin: Alignment.topLeft, end: Alignment.bottomRight))),
        title: Text('Facility Management', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white)),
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
                      const GButton(icon: Icons.handyman_outlined, text: 'Action Center'),
                      const GButton(icon: Icons.domain_verification_outlined, text: 'Equipment'),
                      GButton(icon: Icons.chat_bubble_outline, text: 'Messages', leading: unreadCount > 0 ? Badge(backgroundColor: Colors.red, label: Text(unreadCount.toString(), style: const TextStyle(color: Colors.white)), child: Icon(Icons.chat_bubble_outline, color: _selectedIndex == 2 ? Colors.white : Colors.grey.shade600)) : null)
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

class MaintenanceTicketsTab extends StatelessWidget {
  final String staffName;
  const MaintenanceTicketsTab({super.key, required this.staffName});

  Future<void> _updateTicketStatus(BuildContext context, String docId, String newStatus, Color color, IconData icon, String ticketTitle) async {
    HapticFeedback.heavyImpact();
    TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'CONFIRM UPDATE TIME');
    if (t == null) return;

    await FirebaseFirestore.instance.collection('complaints').doc(docId).update({'status': newStatus, 'lastUpdatedManualTime': t.format(context), 'lastUpdatedTimestamp': FieldValue.serverTimestamp()});
    await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Ticket Status Updated', 'details': 'Marked "$ticketTitle" as $newStatus at ${t.format(context)}', 'performedBy': staffName, 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
    if (context.mounted) _showAnimatedSuccess(context, 'Ticket Marked as $newStatus', color: color, icon: icon);
  }

  Color _getStatusColor(String status) { if (status == 'Resolved') return Colors.green; if (status == 'In Progress') return Colors.blue; return Colors.orange; }
  IconData _getStatusIcon(String status) { if (status == 'Resolved') return Icons.check_circle; if (status == 'In Progress') return Icons.engineering; return Icons.warning_amber_rounded; }

  // --- Category and Priority Helpers ---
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
              String text = latestMsg['text'] ?? ''; String sender = latestMsg['senderName'] ?? 'Admin'; String time = latestMsg['manualTime'] ?? '';
              return Container(margin: const EdgeInsets.only(bottom: 24), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.red.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))]), child: Row(children: [Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.red.shade100, shape: BoxShape.circle), child: Icon(Icons.campaign, color: Colors.red.shade700, size: 28)), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text('HOSPITAL BROADCAST', style: GoogleFonts.poppins(color: Colors.red.shade800, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)), Text(time, style: GoogleFonts.poppins(color: Colors.red.shade700, fontWeight: FontWeight.bold, fontSize: 10))]), const SizedBox(height: 4), Text(text, style: GoogleFonts.poppins(color: Colors.red.shade900, fontSize: 14, fontWeight: FontWeight.w500)), const SizedBox(height: 6), Text('Posted by: $sender', style: GoogleFonts.poppins(color: Colors.red.shade400, fontSize: 11, fontStyle: FontStyle.italic))]))])).animate().fade(duration: 600.ms).slideY(begin: -0.2, end: 0, curve: Curves.easeOutBack);
            },
          ),

          Text('Welcome, $staffName', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('Track and resolve hospital facility issues', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
          const SizedBox(height: 24),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('complaints').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)));
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.verified, size: 64, color: Colors.green), const SizedBox(height: 16), Text('No active facility issues!', style: GoogleFonts.poppins(color: Colors.grey.shade600))]));

                final complaints = snapshot.data!.docs.toList();
                int pending = 0; int inProgress = 0; int resolved = 0;
                for(var doc in complaints) { String stat = (doc.data() as Map<String, dynamic>)['status'] ?? ''; if (stat == 'Pending') pending++; else if (stat == 'In Progress') inProgress++; else resolved++; }

                // --- Complex Sorting (Priority > Status > Time) ---
                complaints.sort((a, b) {
                  Map<String, dynamic> dataA = a.data() as Map<String, dynamic>;
                  Map<String, dynamic> dataB = b.data() as Map<String, dynamic>;

                  // 1. Sort by Priority First
                  String priorityA = dataA['priority'] ?? 'Normal';
                  String priorityB = dataB['priority'] ?? 'Normal';
                  int getPriorityRank(String p) {
                    if (p == 'Critical') return 1;
                    if (p == 'High') return 2;
                    return 3;
                  }
                  int priorityCompare = getPriorityRank(priorityA).compareTo(getPriorityRank(priorityB));
                  if (priorityCompare != 0) return priorityCompare;

                  // 2. Sort by Status Second
                  String statusA = dataA['status']?.toString() ?? 'Pending';
                  String statusB = dataB['status']?.toString() ?? 'Pending';
                  int getRank(String s) {
                    if (s == 'Pending') return 1;
                    if (s == 'In Progress') return 2;
                    return 3;
                  }
                  int rankCompare = getRank(statusA).compareTo(getRank(statusB));
                  if (rankCompare != 0) return rankCompare;

                  // 3. Sort by Time Third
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
                          String lastUpdate = data['lastUpdatedManualTime'] ?? _formatTimestamp(data['timestamp'] as Timestamp?);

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
                                      leading: CircleAvatar(backgroundColor: statusColor.withOpacity(0.15), child: Icon(categoryIcon, color: statusColor)),
                                      title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                                      subtitle: Padding(
                                          padding: const EdgeInsets.only(top: 8.0),
                                          child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(data['description']?.toString() ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 13)),
                                                const SizedBox(height: 6),
                                                Text('Last Event: $lastUpdate', style: GoogleFonts.poppins(color: Colors.grey.shade800, fontSize: 11, fontWeight: FontWeight.bold)),
                                                const SizedBox(height: 12),
                                                Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Text('Zone: ${data['department']} • By: ${data['submittedBy']}', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontSize: 11, fontWeight: FontWeight.w600)),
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
    );
  }

  Widget _buildMiniMetric(String label, String value, Color color) {
    return Expanded(child: Container(padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(0.5))), child: Column(children: [Text(value, style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: color)), Text(label, style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600, color: color.withOpacity(0.8)))])));
  }
}

class EquipmentStatusTab extends StatefulWidget {
  final String staffName;
  const EquipmentStatusTab({super.key, required this.staffName});
  @override
  State<EquipmentStatusTab> createState() => _EquipmentStatusTabState();
}

class _EquipmentStatusTabState extends State<EquipmentStatusTab> {
  final Map<String, bool> _systemChecks = { 'Main Generator': true, 'ICU Oxygen Manifold': true, 'ER HVAC System': true, 'Surgical Theater Lighting': true, 'Water Pump Station 1': true, 'Elevator Bank A': false, };

  void _toggleSystem(String key, bool value) async {
    TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'CONFIRM TOGGLE TIME');
    if (t == null) { setState(() {}); return; }
    HapticFeedback.selectionClick(); setState(() => _systemChecks[key] = value);
    await FirebaseFirestore.instance.collection('activity_logs').add({'action': 'Equipment Status Changed', 'details': 'Toggled $key to ${value ? "Online" : "Offline"} at ${t.format(context)}', 'performedBy': widget.staffName, 'category': 'system', 'timestamp': FieldValue.serverTimestamp()});
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Infrastructure Status', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), Text('Daily checklist for core hospital systems', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)), const SizedBox(height: 24),
          Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)]), borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))]), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('System Health', style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14)), const SizedBox(height: 4), Text('Monitoring 6 Vital Nodes', style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.bold))]), Icon(Icons.health_and_safety, color: Colors.white.withOpacity(0.8), size: 40)])).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
          const SizedBox(height: 32), Text('Vital Systems Array', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))), const SizedBox(height: 16),
          ..._systemChecks.entries.map((entry) {
            String name = entry.key; bool isOnline = entry.value; int index = _systemChecks.keys.toList().indexOf(name);
            return Container(margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: isOnline ? Colors.transparent : Colors.red.shade200, width: 2), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))]), child: ListTile(contentPadding: const EdgeInsets.all(12), leading: CircleAvatar(radius: 24, backgroundColor: isOnline ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1), child: Icon(isOnline ? Icons.power : Icons.power_off, color: isOnline ? Colors.green : Colors.red)), title: Text(name, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)), subtitle: Text(isOnline ? 'Online & Operational' : 'Maintenance Required', style: GoogleFonts.poppins(color: isOnline ? Colors.green.shade700 : Colors.red.shade700, fontSize: 12, fontWeight: FontWeight.w600)), trailing: Switch(value: isOnline, activeColor: Colors.green, inactiveThumbColor: Colors.red, inactiveTrackColor: Colors.red.shade100, onChanged: (val) => _toggleSystem(name, val)))).animate().fade(duration: 400.ms, delay: (50 * index).ms).slideX(begin: 0.1, end: 0);
          }),
        ],
      ),
    );
  }
}