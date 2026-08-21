import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_nav_bar/google_nav_bar.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'main.dart';

class GeneralStaffDashboard extends StatefulWidget {
  const GeneralStaffDashboard({super.key});

  @override
  State<GeneralStaffDashboard> createState() => _GeneralStaffDashboardState();
}

class _GeneralStaffDashboardState extends State<GeneralStaffDashboard> {
  int _selectedIndex = 0;
  String _staffName = "Loading...";
  String _staffRole = "";
  String _staffDept = "";
  final User? currentUser = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _fetchStaffProfile();
  }

  Future<void> _fetchStaffProfile() async {
    if (currentUser != null) {
      DocumentSnapshot profile = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (profile.exists && mounted) {
        setState(() {
          _staffName = profile['name'] ?? 'Staff Member';
          _staffRole = profile['role'] ?? 'General Staff';
          _staffDept = profile['department'] ?? 'Hospital';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      GeneralHomeTab(staffName: _staffName, staffRole: _staffRole, staffDept: _staffDept),
      GeneralMessagesTab(staffDept: _staffDept),
      GeneralLogIssueTab(staffName: _staffName, staffDept: _staffDept, currentUser: currentUser),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Text('Staff Portal', style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white)),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () async {
              HapticFeedback.mediumImpact();
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
              }
            },
          )
        ],
      ),
      body: tabs[_selectedIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(blurRadius: 20, color: Colors.black.withOpacity(.1))],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8),
            child: GNav(
              rippleColor: Colors.grey[300]!,
              hoverColor: Colors.grey[100]!,
              gap: 8,
              activeColor: Colors.white,
              iconSize: 24,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              duration: const Duration(milliseconds: 400),
              tabBackgroundColor: const Color(0xFF1B3B6F),
              color: Colors.grey.shade600,
              textStyle: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
              tabs: const [
                GButton(icon: Icons.campaign_outlined, text: 'Home / Alerts'),
                GButton(icon: Icons.chat_bubble_outline, text: 'Messages'),
                GButton(icon: Icons.report_problem_outlined, text: 'Log Issue'),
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
}

// ==========================================
// TAB 1: HOME & ALERTS
// ==========================================
class GeneralHomeTab extends StatelessWidget {
  final String staffName;
  final String staffRole;
  final String staffDept;

  const GeneralHomeTab({super.key, required this.staffName, required this.staffRole, required this.staffDept});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text('Welcome, $staffName', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('$staffRole • $staffDept', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 30),

          Text('Live Announcements', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          const SizedBox(height: 16),

          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('support_chats')
                .doc('Hospital Announcements')
                .collection('messages')
                .orderBy('timestamp', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Text('No active broadcasts.', style: GoogleFonts.poppins(color: Colors.grey)),
                  ),
                );
              }

              final messages = snapshot.data!.docs;

              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  var data = messages[index].data() as Map<String, dynamic>;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.red.shade200, width: 2),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.campaign, color: Colors.red.shade700, size: 28),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('HOSPITAL BROADCAST', style: GoogleFonts.poppins(color: Colors.red.shade800, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1)),
                              const SizedBox(height: 4),
                              Text(data['text'] ?? '', style: GoogleFonts.poppins(color: Colors.red.shade900, fontSize: 14, fontWeight: FontWeight.w500)),
                              const SizedBox(height: 6),
                              Text('Posted by: ${data['senderName'] ?? 'HOD'}', style: GoogleFonts.poppins(color: Colors.red.shade400, fontSize: 11, fontStyle: FontStyle.italic)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ).animate().fade(duration: 400.ms, delay: (50 * index).ms).slideY(begin: 0.1, end: 0);
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

// ==========================================
// TAB 2: GENERAL MESSAGES
// ==========================================
class GeneralMessagesTab extends StatelessWidget {
  final String staffDept;
  const GeneralMessagesTab({super.key, required this.staffDept});

  void _openChat(BuildContext context, String title, IconData icon, Color color) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => ChatScreen(chatTitle: title, themeColor: color, icon: icon),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(1.0, 0.0), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          );
        },
      ),
    );
  }

  Widget _buildChatOption(BuildContext context, String title, IconData icon, Color color, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      color: Colors.white,
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(backgroundColor: color.withOpacity(0.2), child: Icon(icon, color: color)),
        title: Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
        onTap: () {
          HapticFeedback.lightImpact();
          _openChat(context, title, icon, color);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Support Channels', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('Contact administration securely', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
          const SizedBox(height: 24),

          Expanded(
            child: ListView(
              children: [
                _buildChatOption(context, 'IT Support', Icons.computer, Colors.green, 'For login issues or hardware requests'),
                _buildChatOption(context, 'HR', Icons.people, Colors.purple, 'For payroll, leave, or compliance'),
                _buildChatOption(context, 'Admin', Icons.shield, Colors.blue, 'General facility administration'),
              ].animate(interval: 50.ms).fade().slideX(begin: 0.1, end: 0),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// TAB 3: LOG ISSUE
// ==========================================
class GeneralLogIssueTab extends StatefulWidget {
  final String staffName;
  final String staffDept;
  final User? currentUser;

  const GeneralLogIssueTab({super.key, required this.staffName, required this.staffDept, required this.currentUser});

  @override
  State<GeneralLogIssueTab> createState() => _GeneralLogIssueTabState();
}

class _GeneralLogIssueTabState extends State<GeneralLogIssueTab> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  bool _isSubmitting = false;

  Future<void> _submitComplaint() async {
    if (_titleController.text.isEmpty || _descController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill out all fields'), backgroundColor: Colors.red));
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      await FirebaseFirestore.instance.collection('complaints').add({
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        'submittedBy': widget.staffName,
        'submittedById': widget.currentUser!.uid,
        'department': widget.staffDept,
        'status': 'Pending',
        'timestamp': FieldValue.serverTimestamp(),
      });

      // --- LOG THE ACTIVITY ---
      await FirebaseFirestore.instance.collection('activity_logs').add({
        'action': 'Issue Reported',
        'details': 'Logged ticket: ${_titleController.text.trim()}',
        'performedBy': widget.staffName,
        'category': 'system',
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        HapticFeedback.heavyImpact();
        _titleController.clear();
        _descController.clear();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Issue Submitted Successfully!'), backgroundColor: Colors.green));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 20),
          Text('Log an Issue', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          Text('Tickets go directly to the facility managers', style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey)),
          const SizedBox(height: 30),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 15, offset: const Offset(0, 5))]
            ),
            child: Column(
              children: [
                TextField(
                  controller: _titleController,
                  style: GoogleFonts.poppins(),
                  decoration: InputDecoration(labelText: 'Brief Title', labelStyle: GoogleFonts.poppins(), prefixIcon: const Icon(Icons.title), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _descController,
                  maxLines: 4,
                  style: GoogleFonts.poppins(),
                  decoration: InputDecoration(labelText: 'Detailed Description', labelStyle: GoogleFonts.poppins(), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), alignLabelWithHint: true),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: _isSubmitting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.send),
                    onPressed: _isSubmitting ? null : _submitComplaint,
                    label: Text(_isSubmitting ? 'Sending...' : 'Submit Official Ticket', style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 16)),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange.shade700, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  ),
                ),
              ],
            ),
          ).animate().scale(duration: 400.ms, curve: Curves.easeOutQuad),
        ],
      ),
    );
  }
}

// ==========================================
// LIVE CHAT SCREEN
// ==========================================
class ChatScreen extends StatefulWidget {
  final String chatTitle;
  final Color themeColor;
  final IconData icon;

  const ChatScreen({super.key, required this.chatTitle, required this.themeColor, required this.icon});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final User? currentUser = FirebaseAuth.instance.currentUser;
  String _currentUserName = "Staff";

  @override
  void initState() {
    super.initState();
    _fetchUserName();
  }

  Future<void> _fetchUserName() async {
    if (currentUser != null) {
      var doc = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (doc.exists && mounted) {
        setState(() {
          _currentUserName = doc['name'] ?? 'Staff';
        });
      }
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    String text = _messageController.text.trim();
    _messageController.clear();
    HapticFeedback.lightImpact();

    await FirebaseFirestore.instance
        .collection('support_chats')
        .doc(widget.chatTitle)
        .collection('messages')
        .add({
      'text': text,
      'senderId': currentUser?.uid ?? 'unknown',
      'senderName': _currentUserName,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: widget.themeColor,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.white.withOpacity(0.2),
              child: Icon(widget.icon, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 12),
            Text(widget.chatTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
          ],
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('support_chats')
                  .doc(widget.chatTitle)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text('No messages yet. Say hello!', style: GoogleFonts.poppins(color: Colors.grey)),
                  );
                }

                final messages = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    var data = messages[index].data() as Map<String, dynamic>;
                    bool isMe = data['senderId'] == currentUser?.uid;

                    return Align(
                      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: isMe ? const Color(0xFF1B3B6F) : Colors.white,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(20),
                            topRight: const Radius.circular(20),
                            bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(4),
                            bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(20),
                          ),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isMe) ...[
                              Text(data['senderName'] ?? 'Support', style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.bold, color: widget.themeColor)),
                              const SizedBox(height: 4),
                            ],
                            Text(
                              data['text'] ?? '',
                              style: GoogleFonts.poppins(color: isMe ? Colors.white : Colors.black87, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4))],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: GoogleFonts.poppins(),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: GoogleFonts.poppins(color: Colors.grey),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                        filled: true,
                        fillColor: Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: widget.themeColor,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white, size: 20),
                      onPressed: _sendMessage,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}