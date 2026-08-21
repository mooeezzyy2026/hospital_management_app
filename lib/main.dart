import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';

import 'doctor_dashboard.dart';
import 'hod_dashboard.dart';
import 'global_state.dart';
import 'it_admin_dashboard.dart';
import 'maintenance_dashboard.dart';
import 'general_staff_dashboard.dart';
import 'hr_dashboard.dart';
import 'nurse_mo_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // FORCE LOGOUT LOGIC
  SharedPreferences prefs = await SharedPreferences.getInstance();
  bool rememberMe = prefs.getBool('rememberMe') ?? false;

  if (!rememberMe) {
    await FirebaseAuth.instance.signOut();
  }

  runApp(const HospitalApp());
}

class HospitalApp extends StatelessWidget {
  const HospitalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, currentTheme, child) {
        return ValueListenableBuilder<String>(
          valueListenable: appLanguage,
          builder: (context, currentLang, child) {
            return MaterialApp(
              title: 'Life Care Hospital',
              debugShowCheckedModeBanner: false,
              themeMode: currentTheme,

              theme: ThemeData(
                brightness: Brightness.light,
                colorSchemeSeed: const Color(0xFF1B3B6F),
                scaffoldBackgroundColor: const Color(0xFFF4F7F6),
                inputDecorationTheme: InputDecorationTheme(
                  labelStyle: GoogleFonts.poppins(color: Colors.black87),
                  hintStyle: GoogleFonts.poppins(color: Colors.black54),
                ),
                textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme).apply(
                  bodyColor: Colors.black,
                  displayColor: Colors.black,
                ),
                useMaterial3: true,
              ),
              darkTheme: ThemeData(
                brightness: Brightness.dark,
                colorSchemeSeed: const Color(0xFF1B3B6F),
                scaffoldBackgroundColor: const Color(0xFF121212),
                textTheme: GoogleFonts.poppinsTextTheme(ThemeData.dark().textTheme).apply(
                  bodyColor: Colors.white,
                  displayColor: Colors.white,
                ),
                useMaterial3: true,
              ),
              home: const AuthWrapper(),
            );
          },
        );
      },
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }

        if (authSnapshot.hasData && authSnapshot.data != null) {
          return FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance.collection('staff').doc(authSnapshot.data!.uid).get(),
            builder: (context, roleSnapshot) {
              if (roleSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFF1B3B6F))));
              }

              if (roleSnapshot.hasData && roleSnapshot.data!.exists) {
                String role = roleSnapshot.data!['role'] ?? 'Staff';

                // REMOVED CONST FROM DASHBOARDS
                if (role == 'HOD') {
                  return HODDashboard();
                } else if (role == 'Admin Staff' || role == 'IT Admin' || role == 'IT Support') {
                  return ITAdminDashboard();
                } else if (role == 'Maintenance' || role == 'Facility Manager' || role.contains('Maintenance')) {
                  return MaintenanceDashboard();
                } else if (role == 'HR Manager' || role == 'HR') {
                  return HRDashboard();
                } else if (role == 'Nurse' || role == 'Medical Officer') {
                  return NurseMODashboard();
                } else if (role == 'Doctor' || role == 'Chief Medical Officer' || role == 'Surgeon' || role == 'Radiologist') {
                  return DoctorDashboard();
                } else {
                  return GeneralStaffDashboard();
                }
              }
              return const LoginScreen();
            },
          );
        }
        return const LoginScreen();
      },
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _rememberMe = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  PageRouteBuilder _slideRoute(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curveAnimation = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
        return SlideTransition(
          position: Tween<Offset>(begin: const Offset(1.0, 0.0), end: Offset.zero).animate(curveAnimation),
          child: FadeTransition(opacity: curveAnimation, child: child),
        );
      },
    );
  }

  Future<void> _loginToFirebase() async {
    HapticFeedback.lightImpact();
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter email and password'), backgroundColor: Colors.red));
      return;
    }

    setState(() => _isLoading = true);

    try {
      UserCredential userCred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      DocumentSnapshot userProfile = await FirebaseFirestore.instance.collection('staff').doc(userCred.user!.uid).get();

      if (mounted) {
        if (userProfile.exists) {
          HapticFeedback.heavyImpact();

          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setBool('rememberMe', _rememberMe);

          String role = userProfile['role'] ?? 'Staff';

          // REMOVED CONST FROM DASHBOARDS
          if (role == 'HOD') {
            Navigator.pushReplacement(context, _slideRoute(HODDashboard()));
          } else if (role == 'Admin Staff' || role == 'IT Admin' || role == 'IT Support') {
            Navigator.pushReplacement(context, _slideRoute(ITAdminDashboard()));
          } else if (role == 'Maintenance' || role == 'Facility Manager' || role.contains('Maintenance')) {
            Navigator.pushReplacement(context, _slideRoute(MaintenanceDashboard()));
          } else if (role == 'HR Manager' || role == 'HR') {
            Navigator.pushReplacement(context, _slideRoute(HRDashboard()));
          } else if (role == 'Nurse' || role == 'Medical Officer') {
            Navigator.pushReplacement(context, _slideRoute(NurseMODashboard()));
          } else if (role == 'Doctor' || role == 'Chief Medical Officer' || role == 'Surgeon' || role == 'Radiologist') {
            Navigator.pushReplacement(context, _slideRoute(DoctorDashboard()));
          } else {
            Navigator.pushReplacement(context, _slideRoute(GeneralStaffDashboard()));
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile not found in database.'), backgroundColor: Colors.orange));
        }
      }
    } on FirebaseAuthException catch (e) {
      HapticFeedback.heavyImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? 'Login failed'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showContactITDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(Icons.admin_panel_settings, color: Color(0xFF1B3B6F)),
            const SizedBox(width: 12),
            Text('Contact IT', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
          ],
        ),
        content: Text(
          'For security compliance, self-service password resets are disabled.\n\nPlease contact the IT Administration desk to provision new credentials or reset your current password.',
          style: GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 14),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B3B6F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Understood', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF1B3B6F), Color(0xFF00B4DB)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Container(
                    padding: const EdgeInsets.all(40.0),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(32),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 40, offset: const Offset(0, 20))
                        ]
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Hero(
                          tag: 'hospital_logo',
                          child: Image.asset('assets/logo.png', height: 100),
                        ),
                        const SizedBox(height: 24),

                        Text('Life Care Hospital', textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold, color: const Color(0xFF1B3B6F))),
                        Text('Secure Staff Portal', textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey.shade600)),
                        const SizedBox(height: 40),

                        TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.w500, fontSize: 16),
                            decoration: InputDecoration(
                              labelText: 'Email Address',
                              labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700),
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                            )
                        ),
                        const SizedBox(height: 20),

                        TextFormField(
                            controller: _passwordController,
                            obscureText: true,
                            style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.w500, fontSize: 16),
                            decoration: InputDecoration(
                              labelText: 'Password',
                              labelStyle: GoogleFonts.poppins(color: Colors.grey.shade700),
                              prefixIcon: const Icon(Icons.lock_outline),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                            )
                        ),
                        const SizedBox(height: 12),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(children: [
                              Checkbox(
                                  value: _rememberMe,
                                  activeColor: const Color(0xFF1B3B6F),
                                  onChanged: (v) {
                                    HapticFeedback.lightImpact();
                                    setState(() => _rememberMe = v!);
                                  }
                              ),
                              Text('Remember me', style: GoogleFonts.poppins(fontSize: 13, color: Colors.black87))
                            ]),
                            TextButton(
                                onPressed: () {
                                  HapticFeedback.lightImpact();
                                  _showContactITDialog();
                                },
                                child: Text('Forgot Password?', style: GoogleFonts.poppins(color: const Color(0xFF1B3B6F), fontWeight: FontWeight.w600, fontSize: 13))
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        ElevatedButton(
                          onPressed: _isLoading ? null : _loginToFirebase,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF1B3B6F),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 5,
                          ),
                          child: _isLoading
                              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : Text('Secure Login', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}