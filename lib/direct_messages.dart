import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_animate/flutter_animate.dart';

class DirectMessagesTab extends StatefulWidget {
  const DirectMessagesTab({super.key});

  @override
  State<DirectMessagesTab> createState() => _DirectMessagesTabState();
}

class _DirectMessagesTabState extends State<DirectMessagesTab> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  String _currentUserName = "Staff";
  bool _isInbox = true;

  // --- NEW: Tracks which WhatsApp-style chat is currently open ---
  String? _activeChatUserId;
  String? _activeChatUserName;

  @override
  void initState() {
    super.initState();
    _fetchUserName();
  }

  Future<void> _fetchUserName() async {
    if (currentUser != null) {
      var doc = await FirebaseFirestore.instance.collection('staff').doc(currentUser!.uid).get();
      if (doc.exists && mounted) setState(() => _currentUserName = doc['name'] ?? 'Staff');
    }
  }

  // Marks all messages from a specific sender as read when you open their chat
  Future<void> _markAsRead(String chatPartnerId) async {
    if (currentUser == null) return;
    var unread = await FirebaseFirestore.instance.collection('direct_messages')
        .where('receiverId', isEqualTo: currentUser!.uid)
        .where('senderId', isEqualTo: chatPartnerId)
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in unread.docs) {
      doc.reference.update({'isRead': true});
    }
  }

  void _showComposeMessageDialog({String? prefillReceiverId}) {
    HapticFeedback.lightImpact();
    final _messageController = TextEditingController();
    final _timeController = TextEditingController();
    String? _selectedReceiverId = prefillReceiverId;
    String? _selectedReceiverName;
    bool _isSending = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
          builder: (context, setStateDialog) => AlertDialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Text('New Direct Message', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('staff').orderBy('name').snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) return const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator());

                      List<DropdownMenuItem<String>> staffItems = [];
                      if (snapshot.hasData) {
                        for (var doc in snapshot.data!.docs) {
                          if (doc.id != currentUser?.uid) {
                            staffItems.add(DropdownMenuItem(value: doc.id, child: Text('${doc['name']} (${doc['role']})', style: GoogleFonts.poppins(color: Colors.black, fontSize: 13))));
                          }
                        }
                      }

                      return DropdownButtonFormField<String>(
                        value: _selectedReceiverId,
                        isExpanded: true,
                        dropdownColor: Colors.white,
                        style: GoogleFonts.poppins(color: Colors.black),
                        decoration: InputDecoration(labelText: '1. Select Recipient', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), prefixIcon: const Icon(Icons.person, color: Colors.grey), filled: true, fillColor: Colors.grey.shade50),
                        items: staffItems,
                        onChanged: (val) {
                          setStateDialog(() {
                            _selectedReceiverId = val;
                            _selectedReceiverName = snapshot.data!.docs.firstWhere((doc) => doc.id == val)['name'];
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _timeController, readOnly: true, style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(labelText: "2. Confirm Time (Mandatory)", labelStyle: GoogleFonts.poppins(color: Colors.red.shade700), prefixIcon: const Icon(Icons.access_time, color: Colors.red), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.red.shade50),
                    onTap: () async {
                      TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'TIME OF MESSAGE');
                      if (t != null) setStateDialog(() => _timeController.text = t.format(context));
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(controller: _messageController, maxLines: 4, style: GoogleFonts.poppins(color: Colors.black), decoration: InputDecoration(labelText: '3. Write your message...', labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700), alignLabelWithHint: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.grey.shade50)),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey.shade600, fontWeight: FontWeight.bold))),
              ElevatedButton.icon(
                icon: _isSending ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.send),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1B3B6F), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                label: Text(_isSending ? 'Sending...' : 'Send Message', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                onPressed: _isSending ? null : () async {
                  if (_selectedReceiverId == null || _timeController.text.isEmpty || _messageController.text.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill all fields.'), backgroundColor: Colors.red)); return;
                  }
                  if (_selectedReceiverName == null) {
                    var doc = await FirebaseFirestore.instance.collection('staff').doc(_selectedReceiverId).get();
                    _selectedReceiverName = doc['name'];
                  }
                  setStateDialog(() => _isSending = true);

                  try {
                    await FirebaseFirestore.instance.collection('direct_messages').add({
                      'senderId': currentUser!.uid,
                      'senderName': _currentUserName,
                      'receiverId': _selectedReceiverId,
                      'receiverName': _selectedReceiverName,
                      'text': _messageController.text.trim(),
                      'manualTime': _timeController.text,
                      'isRead': false,
                      'timestamp': FieldValue.serverTimestamp(),
                    });

                    if (context.mounted) {
                      Navigator.pop(context);
                      HapticFeedback.heavyImpact();
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message Sent Successfully!'), backgroundColor: Colors.green));
                    }
                  } finally {
                    setStateDialog(() => _isSending = false);
                  }
                },
              ),
            ],
          )
      ),
    );
  }

  void _deleteMessage(String docId) async {
    HapticFeedback.heavyImpact();
    await FirebaseFirestore.instance.collection('direct_messages').doc(docId).delete();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message deleted.'), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    // --- WHATSAPP-STYLE LIVE CHAT ROUTING ---
    // If an active chat is selected, show the full conversation history screen instead of the Inbox.
    if (_activeChatUserId != null) {
      return LiveChatScreen(
        chatPartnerId: _activeChatUserId!,
        chatPartnerName: _activeChatUserName!,
        currentUserName: _currentUserName,
        onBack: () {
          setState(() {
            _activeChatUserId = null;
            _activeChatUserName = null;
          });
        },
      );
    }

    // --- STANDARD INBOX/SENT VIEW ---
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showComposeMessageDialog,
        backgroundColor: const Color(0xFF1B3B6F),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit),
        label: Text('Compose', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),
            Text('Direct Messages', style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
            Text('Communicate securely with hospital staff', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 24),

            // INBOX / SENT TOGGLE BUTTONS
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () { HapticFeedback.selectionClick(); setState(() => _isInbox = true); },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isInbox ? const Color(0xFF1B3B6F) : Colors.white,
                      foregroundColor: _isInbox ? Colors.white : Colors.grey.shade700,
                      elevation: _isInbox ? 4 : 0,
                      side: BorderSide(color: _isInbox ? Colors.transparent : Colors.grey.shade300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('Inbox', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () { HapticFeedback.selectionClick(); setState(() => _isInbox = false); },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: !_isInbox ? const Color(0xFF1B3B6F) : Colors.white,
                      foregroundColor: !_isInbox ? Colors.white : Colors.grey.shade700,
                      elevation: !_isInbox ? 4 : 0,
                      side: BorderSide(color: !_isInbox ? Colors.transparent : Colors.grey.shade300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('Sent', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // MESSAGE LIST STREAM
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('direct_messages').snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('No messages to display.', style: GoogleFonts.poppins(color: Colors.grey)));

                  // Filter safely locally based on Inbox or Sent
                  var messages = snapshot.data!.docs.where((doc) {
                    var data = doc.data() as Map<String, dynamic>;
                    if (_isInbox) {
                      return data['receiverId'] == currentUser?.uid;
                    } else {
                      return data['senderId'] == currentUser?.uid;
                    }
                  }).toList();

                  if (messages.isEmpty) return Center(child: Text(_isInbox ? 'Your inbox is empty.' : 'You haven\'t sent any messages.', style: GoogleFonts.poppins(color: Colors.grey)));

                  // Group by User to ensure one row per conversation (WhatsApp Style)
                  Map<String, DocumentSnapshot> groupedChats = {};
                  for (var doc in messages) {
                    var data = doc.data() as Map<String, dynamic>;
                    String chatPartnerId = _isInbox ? data['senderId'] : data['receiverId'];

                    if (!groupedChats.containsKey(chatPartnerId)) {
                      groupedChats[chatPartnerId] = doc;
                    } else {
                      // Compare timestamps to keep only the newest message for the preview
                      Timestamp? currentTs = (groupedChats[chatPartnerId]!.data() as Map)['timestamp'] as Timestamp?;
                      Timestamp? newTs = data['timestamp'] as Timestamp?;
                      if (newTs != null && (currentTs == null || newTs.compareTo(currentTs) > 0)) {
                        groupedChats[chatPartnerId] = doc;
                      }
                    }
                  }

                  var displayMessages = groupedChats.values.toList();

                  // Sort by newest message
                  displayMessages.sort((a, b) {
                    Timestamp? tA = (a.data() as Map)['timestamp'] as Timestamp?;
                    Timestamp? tB = (b.data() as Map)['timestamp'] as Timestamp?;
                    if (tA == null && tB == null) return 0;
                    if (tA == null) return -1;
                    if (tB == null) return 1;
                    return tB.compareTo(tA);
                  });

                  return ListView.builder(
                    itemCount: displayMessages.length,
                    itemBuilder: (context, index) {
                      var doc = displayMessages[index];
                      var data = doc.data() as Map<String, dynamic>;

                      String partnerId = _isInbox ? data['senderId'] : data['receiverId'];
                      String partnerName = _isInbox ? data['senderName'] ?? 'Unknown' : 'To: ${data['receiverName']}';
                      String timeStr = data['manualTime'] ?? 'Time Pending';

                      bool isUnread = _isInbox && (data['isRead'] == false);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Slidable(
                          endActionPane: ActionPane(
                            motion: const StretchMotion(),
                            children: [
                              SlidableAction(
                                onPressed: (context) => _deleteMessage(doc.id),
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                                icon: Icons.delete,
                                label: 'Delete',
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ],
                          ),
                          child: Container(
                            decoration: BoxDecoration(color: isUnread ? Colors.blue.shade50 : Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.blue.withOpacity(0.1)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))]),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: CircleAvatar(
                                backgroundColor: _isInbox ? Colors.blue.shade100 : Colors.grey.shade100,
                                child: Icon(_isInbox ? Icons.inbox : Icons.send, color: _isInbox ? Colors.blue.shade700 : Colors.grey),
                              ),
                              title: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text(partnerName, style: GoogleFonts.poppins(fontWeight: isUnread ? FontWeight.w900 : FontWeight.bold, fontSize: 15, color: Colors.black87), overflow: TextOverflow.ellipsis)),
                                  if (isUnread) Container(margin: const EdgeInsets.only(right: 8), width: 10, height: 10, decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle)),
                                  Text(timeStr, style: GoogleFonts.poppins(color: Colors.red.shade700, fontSize: 10, fontWeight: FontWeight.bold)),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(data['text'] ?? '', style: GoogleFonts.poppins(color: Colors.grey.shade800, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),

                              // --- OPENS THE FULL CONVERSATION ON TAP ---
                              onTap: () {
                                HapticFeedback.selectionClick();
                                if (_isInbox) _markAsRead(partnerId);

                                setState(() {
                                  _activeChatUserId = partnerId;
                                  _activeChatUserName = _isInbox ? data['senderName'] : data['receiverName'];
                                });
                              },
                            ),
                          ),
                        ),
                      ).animate().fade(duration: 400.ms, delay: (20 * index).ms).slideX(begin: 0.05, end: 0);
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

// ==========================================
// WHATSAPP-STYLE LIVE CHAT INTERFACE
// ==========================================
class LiveChatScreen extends StatefulWidget {
  final String chatPartnerId;
  final String chatPartnerName;
  final String currentUserName;
  final VoidCallback onBack;

  const LiveChatScreen({
    super.key,
    required this.chatPartnerId,
    required this.chatPartnerName,
    required this.currentUserName,
    required this.onBack
  });

  @override
  State<LiveChatScreen> createState() => _LiveChatScreenState();
}

class _LiveChatScreenState extends State<LiveChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final User? currentUser = FirebaseAuth.instance.currentUser;

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    TimeOfDay? t = await showTimePicker(context: context, initialTime: TimeOfDay.now(), helpText: 'CONFIRM SEND TIME');
    if (t == null) return;

    String text = _messageController.text.trim();
    _messageController.clear();
    HapticFeedback.lightImpact();

    await FirebaseFirestore.instance.collection('direct_messages').add({
      'senderId': currentUser!.uid,
      'senderName': widget.currentUserName,
      'receiverId': widget.chatPartnerId,
      'receiverName': widget.chatPartnerName,
      'text': text,
      'manualTime': t.format(context),
      'isRead': false,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  void _confirmDelete(String docId) {
    HapticFeedback.heavyImpact();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text('Delete Message?', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to permanently delete this message?', style: GoogleFonts.poppins()),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await FirebaseFirestore.instance.collection('direct_messages').doc(docId).delete();
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message Deleted'), backgroundColor: Colors.red));
            },
            child: Text('Delete', style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7F6),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B3B6F),
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white), onPressed: widget.onBack),
        title: Row(
          children: [
            const CircleAvatar(backgroundColor: Colors.white24, child: Icon(Icons.person, color: Colors.white)),
            const SizedBox(width: 12),
            Expanded(child: Text(widget.chatPartnerName, style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white), overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('direct_messages').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return Center(child: Text('Say hello!', style: GoogleFonts.poppins(color: Colors.grey)));

                // Filter to show ONLY the messages between Current User and the selected Chat Partner
                var chatMessages = snapshot.data!.docs.where((doc) {
                  var data = doc.data() as Map<String, dynamic>;
                  bool sentByMe = (data['senderId'] == currentUser?.uid && data['receiverId'] == widget.chatPartnerId);
                  bool sentByThem = (data['senderId'] == widget.chatPartnerId && data['receiverId'] == currentUser?.uid);
                  return sentByMe || sentByThem;
                }).toList();

                if (chatMessages.isEmpty) return Center(child: Text('No previous messages.', style: GoogleFonts.poppins(color: Colors.grey)));

                // Sort newest at the bottom
                chatMessages.sort((a, b) {
                  Timestamp? tA = (a.data() as Map)['timestamp'] as Timestamp?;
                  Timestamp? tB = (b.data() as Map)['timestamp'] as Timestamp?;
                  if (tA == null && tB == null) return 0;
                  if (tA == null) return 1;
                  if (tB == null) return -1;
                  return tB.compareTo(tA);
                });

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  itemCount: chatMessages.length,
                  itemBuilder: (context, index) {
                    var doc = chatMessages[index];
                    var data = doc.data() as Map<String, dynamic>;
                    bool isMe = data['senderId'] == currentUser?.uid;

                    return GestureDetector(
                      onLongPress: () {
                        // Only let users delete their own messages
                        if (isMe) _confirmDelete(doc.id);
                      },
                      child: Align(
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
                            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              Text(data['text'] ?? '', style: GoogleFonts.poppins(color: isMe ? Colors.white : Colors.black87, fontSize: 14)),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(data['manualTime'] ?? '', style: GoogleFonts.poppins(color: isMe ? Colors.white70 : Colors.grey, fontSize: 10)),
                                  if (isMe) ...[
                                    const SizedBox(width: 4),
                                    Icon(Icons.done_all, size: 12, color: data['isRead'] == true ? Colors.blue.shade200 : Colors.white30)
                                  ]
                                ],
                              ),
                            ],
                          ),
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
            decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4))]),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: GoogleFonts.poppins(color: Colors.black),
                      decoration: InputDecoration(
                        hintText: 'Message...',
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
                    backgroundColor: const Color(0xFF1B3B6F),
                    child: IconButton(icon: const Icon(Icons.send, color: Colors.white, size: 20), onPressed: _sendMessage),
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