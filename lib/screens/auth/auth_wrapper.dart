import 'dart:async';

import 'package:casetrack/services/casos_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'login_screen.dart';
import '../home/home_screen.dart';

// --- WRAPPER DE AUTENTICACIÓN ---
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final SupabaseClient _supabase = Supabase.instance.client;
  User? _user;
  // Guardamos la suscripción para poder cancelarla en dispose y evitar fugas
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    _getCurrentUser();
    // LOG: estado inicial de auth
    debugPrint('AuthWrapper: currentUser = ${_supabase.auth.currentUser}');
    _setupAuthListener();
  }

  void _getCurrentUser() {
    final currentUser = _supabase.auth.currentUser;
    setState(() {
      _user = currentUser;
    });
  }

  void _setupAuthListener() {
    _authSub = _supabase.auth.onAuthStateChange.listen((AuthState data) {
      setState(() {
        _user = data.session?.user;
      });
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _user == null
        ? const LoginScreen()
        : ChangeNotifierProvider(
            create: (context) => CasosService()..fetchCasos(),
            child: const HomeScreen(),
          );
  }
}
