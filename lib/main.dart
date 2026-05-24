import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'models/user_profile.dart';
import 'screens/home_router.dart';
import 'screens/login_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('fr', null);
  runApp(const InternTaskApp());
}

class InternTaskApp extends StatefulWidget {
  const InternTaskApp({super.key});

  @override
  State<InternTaskApp> createState() => _InternTaskAppState();
}

class _InternTaskAppState extends State<InternTaskApp> {
  final _auth = AuthService();
  late final _api = ApiClient(_auth);
  UserProfile? _profile;

  Future<void> _onLogin(String email, String password) async {
    await _auth.signIn(email, password);
    final profile = await _api.me();
    setState(() => _profile = profile);
  }

  void _onSignOut() {
    _auth.signOut();
    setState(() => _profile = null);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'InternTask AI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: _profile == null
          ? LoginScreen(onLogin: _onLogin)
          : HomeRouter(
              profile: _profile!,
              api: _api,
              onSignOut: _onSignOut,
            ),
    );
  }
}
