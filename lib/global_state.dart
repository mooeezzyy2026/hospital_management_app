import 'package:flutter/material.dart';

// --- App Settings ---
ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.system);
ValueNotifier<String> appLanguage = ValueNotifier('English (UK)');

// --- Mock User Data ---
String currentDoctorName = "Dr. Elahi";
String currentDoctorSpecialty = "Senior Cardiologist";
String currentDoctorID = "EMP-8492";
String currentDoctorEmail = "dr.elahi@lifecare.com";
String currentDoctorPhone = "+92 300 1234567";

String t(String text) {
  if (appLanguage.value == 'Urdu (اردو)') {
    Map<String, String> translations = {
      'Staff Portal': 'سٹاف پورٹل',
      'Email Address': 'ای میل ایڈریس',
      'Password': 'پاس ورڈ',
      'Remember me': 'مجھے یاد رکھیں',
      'Forgot Password?': 'پاس ورڈ بھول گئے؟',
      'Login as Staff': 'بطور سٹاف لاگ ان کریں',
      'HOD Access': 'ایچ او ڈی رسائی',
      'Are you a patient? Track tests here.': 'کیا آپ مریض ہیں؟ ٹیسٹ یہاں ٹریک کریں۔',
      'Welcome back,': 'خوش آمدید،',
      'Dashboard': 'ڈیش بورڈ',
      'Patients': 'مریض',
      'Profile': 'پروفائل',
      'Log Issue': 'مسئلہ درج کریں',
      'My Active Tasks': 'میرے فعال کام',
      'Today\'s\nAppointments': 'آج کی\nملاقاتیں',
      'Pending\nReports': 'زیر التواء\nرپورٹس',
      'Upcoming Appointments': 'آنے والی ملاقاتیں',
      'General Checkup': 'عمومی چیک اپ',
      'Blood Test Review': 'بلڈ ٹیسٹ کا جائزہ',
      'HR & Admin': 'ایچ آر اور ایڈمن',
      'Request Time Off / Leave': 'چھٹی کی درخواست دیں',
      'Preferences': 'ترجیحات',
      'Push Notifications': 'پش اطلاعات',
      'Language': 'زبان',
      'Dark Mode': 'ڈارک موڈ',
      'Light Mode': 'لائٹ موڈ',
      'System Default': 'سسٹم ڈیفالٹ',
      'Edit Profile': 'پروفائل میں ترمیم کریں',
      'Request Leave': 'چھٹی کی درخواست کریں',
      'Reason for leave (Sick, Vacation, etc.)': 'چھٹی کی وجہ',
      'Submit Request': 'درخواست جمع کروائیں',
      'Select Language': 'زبان منتخب کریں',
      'App Theme': 'ایپ تھیم',
      'Log an Issue': 'ایک مسئلہ لاگ کریں',
      'This will be sent directly to the HOD.': 'یہ براہ راست ایچ او ڈی کو بھیجا جائے گا۔',
      'Urgency Level': 'فوری نوعیت کی سطح',
      'Normal': 'عام',
      'Moderate': 'درمیانہ',
      'Critical': 'اہم',
      'Describe the issue...': 'مسئلے کی وضاحت کریں...',
      'Submit to HOD': 'ایچ او ڈی کو جمع کروائیں',
    };
    return translations[text] ?? text;
  }
  return text;
}

// --- Data Models ---
class TaskItem {
  String title;
  String assignedTo;
  String date;
  String priority;
  String status;
  DateTime? deadline;

  TaskItem({
    required this.title,
    required this.assignedTo,
    required this.date,
    required this.priority,
    this.status = 'Pending',
    this.deadline,
  });
}

class LeaveRequest {
  String staffName;
  String reason;
  String startDate;
  String endDate;
  String status;
  String submittedAt;

  LeaveRequest({
    required this.staffName,
    required this.reason,
    required this.startDate,
    required this.endDate,
    this.status = 'Pending',
    required this.submittedAt,
  });
}

class ComplaintItem {
  String staffName;
  String description;
  String timestamp;
  String priority;
  bool isResolved;

  ComplaintItem({
    required this.staffName,
    required this.description,
    required this.timestamp,
    required this.priority,
    this.isResolved = false,
  });
}

class ChatMessage {
  String sender;
  String receiver;
  String text;
  DateTime timestamp;
  bool isRead;

  ChatMessage({
    required this.sender,
    required this.receiver,
    required this.text,
    required this.timestamp,
    this.isRead = false,
  });
}


List<ComplaintItem> globalComplaints = [];

List<ChatMessage> globalMessages = [

  ChatMessage(
    sender: "HOD",
    receiver: "Dr. Elahi",
    text: "Please come to my office when you have a minute.",
    timestamp: DateTime.now().subtract(const Duration(minutes: 5)),
    isRead: false,
  ),
];

List<TaskItem> globalTasks = [
  TaskItem(
    title: "Review Monthly Ward Reports",
    assignedTo: "Dr. Elahi",
    date: "Oct 10, 9:00 AM",
    priority: "Critical",
    status: "Pending",
    deadline: DateTime.now().subtract(const Duration(days: 1)),
  )
];

List<LeaveRequest> globalLeaveRequests = [];

class AnnouncementItem {
  final String title;
  final String content;
  final String date;

  AnnouncementItem({
    required this.title,
    required this.content,
    required this.date,
  });
}

// Add this global list with a sample announcement
List<AnnouncementItem> globalAnnouncements = [
  AnnouncementItem(
    title: "System Maintenance Notice",
    content: "The internal network will undergo routine optimization tonight at 11:00 PM.",
    date: "June 18",
  ),
];

// --- IT Admin Models & Data ---
class StaffMember {
  String id;
  String name;
  String role;
  String department;
  String email;
  bool isActive;

  StaffMember({
    required this.id,
    required this.name,
    required this.role,
    required this.department,
    required this.email,
    this.isActive = true,
  });
}

List<StaffMember> globalStaffList = [
  StaffMember(id: "EMP-8492", name: "Dr. Elahi", role: "Doctor", department: "Cardiology", email: "dr.elahi@lifecare.com"),
  StaffMember(id: "EMP-8493", name: "Nurse Sarah", role: "Nurse", department: "ICU", email: "sarah@lifecare.com"),
  StaffMember(id: "EMP-8494", name: "Dr. Ahmed", role: "HOD", department: "Cardiology", email: "ahmed.hod@lifecare.com"),
];