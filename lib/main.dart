import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'landing.dart';
import 'login.dart';
import 'admin_dashboard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://tbewggypmqovwprrrdze.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InRiZXdnZ3lwbXFvdndwcnJyZHplIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjQyNDY5MzgsImV4cCI6MjA3OTgyMjkzOH0.jbKxMYeVqvJav21Jj4F5qDZ233smWfjcVhYFS1b_EBY',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Maison Lilac Admin',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        scaffoldBackgroundColor: const Color(0xFFF7E8FF),
      ),
      home: const LandingPage(), // ✅ START DARI LANDING
    );
  }
}

/// ✅ pindahin AuthGate ini boleh tetap di main.dart, atau taruh file auth_gate.dart biar rapi.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final supabase = Supabase.instance.client;

  bool _loading = true;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkSession();

    supabase.auth.onAuthStateChange.listen((_) {
      if (mounted) _checkSession();
    });
  }

  Future<void> _checkSession() async {
    setState(() => _loading = true);

    final session = supabase.auth.currentSession;
    if (session == null) {
      if (!mounted) return;
      setState(() {
        _isAdmin = false;
        _loading = false;
      });
      return;
    }

    final user = supabase.auth.currentUser;
    final role = user?.userMetadata?['role']?.toString();

    if (!mounted) return;
    setState(() {
      _isAdmin = (role == 'admin');
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Colors.deepPurple),
        ),
      );
    }

    return _isAdmin ? const AdminDashboardPage() : const LoginScreen();
  }
}
