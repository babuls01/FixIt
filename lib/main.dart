import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'theme/app_theme.dart';
import 'screens/welcome_screen.dart';
import 'screens/home_screen.dart';
import 'screens/admin_dashboard_screen.dart';

SupabaseClient get supabase => Supabase.instance.client;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://dpmwpgiuffwexcgnykhc.supabase.co',
    publishableKey: 'sb_publishable_C_SshT8PiwBN1ub0rSxJlg_Xq3ULQ40',
  );

  runApp(const FixItApp());
}

class FixItApp extends StatelessWidget {
  const FixItApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FixIt',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  Widget? _target;

  @override
  void initState() {
    super.initState();
    _resolveStartScreen();
  }

  Future<void> _resolveStartScreen() async {
    final session = supabase.auth.currentSession;
    if (session == null) {
      if (mounted) setState(() => _target = const WelcomeScreen());
      return;
    }

    try {
      final profile = await supabase
          .from('profiles')
          .select('role')
          .eq('id', session.user.id)
          .maybeSingle();
      final role = (profile?['role'] ?? 'customer').toString();
      if (mounted) {
        setState(() {
          _target = role == 'admin'
              ? const AdminDashboardScreen()
              : const HomeScreen();
        });
      }
    } catch (_) {
      if (mounted) setState(() => _target = const HomeScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_target != null) return _target!;
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
