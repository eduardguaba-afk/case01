library main;

// ignore_for_file: unused_import

import 'dart:async';
import 'package:casetrack/screens/analisis_geografico_screen.dart';
import 'package:casetrack/services/casos_service.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'dart:math';

import 'package:flutter_animate/flutter_animate.dart';

import 'package:latlong2/latlong.dart' as latlong;
import 'package:open_file/open_file.dart';
import 'package:provider/provider.dart';
import 'dart:io';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xlsio;
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart'; // MOVIDO AQUÍ

import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';
import 'models.dart';
import 'package:casetrack/database_service.dart';

// --- PUNTO DE ENTRADA DE LA APLICACIÓN ---
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('es', null);
  await Supabase.initialize(
    url: 'https://wiicfkofqjqkkmcoxwuu.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndpaWNma29mcWpxa2ttY294d3V1Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjAwMzg3MTksImV4cCI6MjA3NTYxNDcxOX0.K0nMjs9bwKQ0AqvUouQ54D8k-swOwCYNZAdivNKwHEo',
  );


  // Initialize DatabaseService and connect to PostgreSQL
  final databaseService = DatabaseService();
  await databaseService.connect();


  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sistema de Registro Disciplinario',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0A2342),
          primary: const Color(0xFF0A2342),
          secondary: const Color(0xFF5C7AFF),
          surface: Colors.white,
          onPrimary: Colors.white,
          onSecondary: Colors.white,
          onSurface: const Color(0xFF212529),
          error: const Color(0xFFD9534F),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        fontFamily: 'Roboto', 
        textTheme: const TextTheme(
          displayLarge: TextStyle(fontWeight: FontWeight.bold, fontSize: 32.0),
          headlineMedium: TextStyle(fontWeight: FontWeight.w600, fontSize: 24.0),
          bodyMedium: TextStyle(fontSize: 14.0, color: Color(0xFF495057)),
          labelSmall: TextStyle(fontSize: 12.0, color: Color(0xFF6C757D)),
        ),
        inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8.0),
              borderSide:
                  const BorderSide(color: Color(0xFF5C7AFF), width: 1.5),
            ),
            hintStyle: TextStyle(color: Colors.grey[500])),
        textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF0A2342),
        )),
        elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0A2342),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.0)))) ,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: ZoomPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
      ),
      home: const AuthWrapper(),
      debugShowCheckedModeBanner: false,
    );
  }
}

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

// --- PANTALLA DE LOGIN ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isSignUp = false;
  bool _isPasswordVisible = false;
  final DatabaseService _databaseService = DatabaseService();

  String? _emailValidator(String? v) {
    if (v == null || v.isEmpty) return 'Ingrese email';
    if (!v.contains('@')) return 'Email inválido';
    return null;
  }

  String? _passwordValidator(String? v) {
    if (v == null || v.isEmpty) return 'Ingrese contraseña';
    if (v.length < 6) return 'La contraseña debe tener al menos 6 caracteres';
    return null;
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      // Logs para depuración
      debugPrint('--- SIGNIN RESULT ---');
      debugPrint('email: $email');
      debugPrint('session: ${res.session}');
      debugPrint('user: ${res.user}');
      debugPrint('raw response: $res');

      if (res.user != null) {
        await _databaseService.syncUser(res.user!); // Sincronizar usuario con la base de datos local
        if (mounted) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const HomeScreen()),
          );
        }
        return;
      }

      // user == null -> posible confirmación por email pendiente o fallo
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isSignUp 
                ? 'Error en el registro. Intente nuevamente.'
                : 'No se pudo iniciar sesión. Verifique sus credenciales o confirme su email.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e, st) {
      debugPrint('SIGNIN ERROR: $e');
      debugPrint(st.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al iniciar sesión: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
      );

      debugPrint('--- SIGNUP RESULT ---');
      debugPrint('email: $email');
      debugPrint('session: ${res.session}');
      debugPrint('user: ${res.user}');
      debugPrint('raw response: $res');

      if (res.user != null) {
        await _databaseService.syncUser(res.user!); // Sincronizar usuario con la base de datos local
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Registro exitoso. Revise su email para confirmar si aplica.'),
              backgroundColor: Colors.green,
            ),
          );
        }
        // No navegamos automáticamente porque puede requerir confirmación por correo
        return;
      }

      // Si user es null, normalmente indica que se envió email de confirmación
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registro enviado. Revisa tu correo para completar la verificación.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, st) {
      debugPrint('SIGNUP ERROR: $e');
      debugPrint(st.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error en el registro: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _toggleAuthMode() {
    setState(() {
      _isSignUp = !_isSignUp;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A2342),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                margin: const EdgeInsets.only(top: 40, bottom: 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
color: Colors.white.withAlpha(26),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Sistema de Registro Disciplinario',
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            color: Colors.white,
                            fontSize: 32,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Junta Revisora de Asuntos Internos',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                    ),
                  ],
                ),
              ),

              // Formulario de autenticación
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(26),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Text(
                        _isSignUp ? 'Crear Cuenta' : 'Iniciar Sesión',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              color: const Color(0xFF0A2342),
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isSignUp 
                            ? 'Regístrese para acceder al sistema'
                            : 'Ingrese sus credenciales para continuar',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                      const SizedBox(height: 24),

                      // Campo de email
                      TextFormField(
                        controller: _emailController,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: _emailValidator,
                      ),
                      const SizedBox(height: 16),

                      // Campo de contraseña
                      TextFormField(
                        controller: _passwordController,
                        decoration: InputDecoration(
                          labelText: 'Contraseña',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              // Cambia el ícono basado en el estado de _passwordVisible
                              _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                            ),
                            onPressed: () {
                              // Actualiza el estado para alternar la visibilidad
                              setState(() {
                                _isPasswordVisible = !_isPasswordVisible;
                              });
                            },
                          ),
                        ),
                        obscureText: !_isPasswordVisible,
                        validator: _passwordValidator,
                      ),
                      const SizedBox(height: 24),

                      // Botón de acción principal
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : () {
                            if (_isSignUp) {
                              _signUp();
                            } else {
                              _signIn();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0A2342),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : Text(
                                  _isSignUp ? 'Registrarse' : 'Iniciar Sesión',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Botón de cambio de modo
                      TextButton(
                        onPressed: _isLoading ? null : _toggleAuthMode,
                        child: Text(
                          _isSignUp
                              ? '¿Ya tiene una cuenta? Iniciar Sesión'
                              : '¿No tiene cuenta? Registrarse',
                          style: TextStyle(
                            color: const Color(0xFF0A2342),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Información adicional
              Container(
                margin: const EdgeInsets.only(top: 32),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.white.withAlpha(179),
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Sistema seguro de gestión disciplinaria. Sus datos están protegidos.',
                        style: TextStyle(
                          color: Colors.white.withAlpha(179),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- PANTALLA PRINCIPAL CON BOTTOM NAVIGATION ---
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final List<Widget> _screens = [
    const PanelDeControlScreen(),
    const AnalisisGeograficoScreen(),
    const ControlSuspendidosScreen(),
    const ResumenEjecutivoScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _changeScreen(int index) {
    if (index != _currentIndex) {
      setState(() {
        _currentIndex = index;
        _animationController.reset();
        _animationController.forward();
      });
    }
  }

  // CORRECCIÓN: Función _signOut mejorada para cerrar sesión correctamente
  Future<void> _signOut() async {
    try {
      await Supabase.instance.client.auth.signOut();
      // Navegar explícitamente al LoginScreen para una transición más clara
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
      }
    } catch (error) {
      debugPrint('Error al cerrar sesión: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al cerrar sesión: $error'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color azulOscuro = colorScheme.primary;

    return Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(140.0),
          child: AppBar(
            automaticallyImplyLeading: false,
            elevation: 0,
            backgroundColor: azulOscuro,
            flexibleSpace: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 30.0),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8.0),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(51),
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: Icon(
                          Icons.shield_outlined,
                          color: colorScheme.onPrimary,
                          size: 40.0,
                        ),
                      ),
                      const SizedBox(width: 15.0),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sistema de Registro Disciplinario',
                              style: TextStyle(
                                color: colorScheme.onPrimary,
                                fontSize: 24.0,
                                fontWeight: FontWeight.bold,
                              ),
                            ).animate().fadeIn(duration: 600.ms).slideX(begin: -0.1),
                            Text(
                              'Junta Revisora de Asuntos Internos',
                              style: TextStyle(
                                color: colorScheme.onPrimary.withAlpha(204),
                                fontSize: 14.0,
                              ),
                            ).animate().fadeIn(duration: 800.ms).slideX(begin: -0.1),
                          ],
                        ),
                      ),
                      // Botón de logout - CORREGIDO
                      IconButton(
                        icon: Icon(
                          Icons.logout,
                          color: colorScheme.onPrimary,
                        ),
                        onPressed: _signOut, // CORRECCIÓN: Ahora llama a la función corregida
                        tooltip: 'Cerrar Sesión',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        body: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.3, 0.0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: _animationController,
              curve: Curves.easeOutCubic,
            )),
            child: ScaleTransition(
              scale: Tween<double>(
                begin: 0.95,
                end: 1.0,
              ).animate(CurvedAnimation(
                parent: _animationController,
                curve: Curves.easeOutBack,
              )),
              child: _screens[_currentIndex],
            ),
          ),
        ),
        bottomNavigationBar: CurvedNavigationBar(
          backgroundColor: Colors.transparent,
          color: azulOscuro,
          buttonBackgroundColor: colorScheme.secondary,
          animationCurve: Curves.easeInOut,
          animationDuration: const Duration(milliseconds: 400),
          height: 60,
          index: _currentIndex,
          items: const [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.bar_chart_outlined, color: Colors.white),
                SizedBox(height: 4),
                Text('Panel', 
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500))
              ],
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.map_outlined, color: Colors.white),
                SizedBox(height: 4),
                Text('Mapa', 
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500))
              ],
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.gavel_outlined, color: Colors.white),
                SizedBox(height: 4),
                Text('Suspendidos', 
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500))
              ],
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.summarize_outlined, color: Colors.white),
                SizedBox(height: 4),
                Text('Resumen', 
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500))
              ],
            ),
          ],
                    onTap: _changeScreen,
                  ).animate().fadeIn(duration: 1000.ms),  
                );
              
  }
}

// --- PANTALLA DE CONTROL DE SUSPENDIDOS ---
class ControlSuspendidosScreen extends StatefulWidget {
  const ControlSuspendidosScreen({super.key});

  @override
  State<ControlSuspendidosScreen> createState() => _ControlSuspendidosScreenState();
}

class _ControlSuspendidosScreenState extends State<ControlSuspendidosScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Widget _buildMetricCardEspecial({
    required IconData iconData,
    required Color iconColor,
    required String value,
    required String label,
    required Color backgroundColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(13),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8.0),
            ),
            child: Icon(iconData, color: iconColor, size: 24.0),
          ),
          const SizedBox(height: 16.0),
          Text(
            value,
            style: TextStyle(
              fontSize: 28.0,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCasosList(BuildContext context, List<CasoDisciplinario> casos, String titulo, IconData icono) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icono, color: Theme.of(context).primaryColor),
              const SizedBox(width: 8.0),
              Text(
                titulo,
                style: TextStyle(
                  fontSize: 18.0,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(width: 8.0),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Text(
                  casos.length.toString(),
                  style: TextStyle(
                    color: Theme.of(context).primaryColor,
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          if (casos.isEmpty)
            Container(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Icon(Icons.check_circle_outline, size: 48, color: Colors.green[400]),
                  const SizedBox(height: 16.0),
                  Text(
                    'No hay casos en esta categoría',
                    style: TextStyle(
                      fontSize: 16.0,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: casos.map((caso) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8.0),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              caso.numeroCaso,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.0,
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              caso.nombreFuncionario,
                              style: TextStyle(
                                fontSize: 12.0,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              caso.provincia,
                              style: TextStyle(
                                fontSize: 11.0,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                        decoration: BoxDecoration(
                          color: caso.estado == 'Suspendido' ? Colors.orange[100] : Colors.red[100],
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: Text(
                          caso.estado == 'Suspendido' ? 'SUSPENDIDO' : 'JUDICIALIZADO',
                          style: TextStyle(
                            color: caso.estado == 'Suspendido' ? Colors.orange[800] : Colors.red[800],
                            fontSize: 10.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32.0),
            
            // Tarjetas de métricas para suspendidos y judicializados
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                final casosSuspendidos = casosService.casosDisciplinarios
                    .where((caso) => caso.estado == 'Suspendido')
                    .length;
                
                final casosJudicializados = casosService.casosDisciplinarios
                    .where((caso) => caso.estado == 'Judicializado')
                    .length;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    bool useSingleColumn = constraints.maxWidth < 650;
                    return useSingleColumn
                        ? Column(
                            children: [
                              _buildMetricCardEspecial(
                                iconData: Icons.pause_circle_outline,
                                iconColor: Colors.orange[800]!,
                                value: casosSuspendidos.toString(),
                                label: "Casos Suspendidos",
                                backgroundColor: Colors.orange[50]!,
                              ).animate().fadeIn(duration: 400.ms).slideY(begin: 20),
                              const SizedBox(height: 16),
                              _buildMetricCardEspecial(
                                iconData: Icons.gavel_rounded,
                                iconColor: Color(0xFF8E24AA),
                                value: casosJudicializados.toString(),
                                label: "Casos Judicializados",
                                backgroundColor: Color(0xFFF3E5F5),
                              ).animate().fadeIn(duration: 500.ms).slideY(begin: 20),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: _buildMetricCardEspecial(
                                  iconData: Icons.pause_circle_outline,
                                  iconColor: Colors.orange[800]!,
                                  value: casosSuspendidos.toString(),
                                  label: "Casos Suspendidos",
                                  backgroundColor: Colors.orange[50]!,
                                ).animate().fadeIn(duration: 400.ms).slideX(begin: -20),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildMetricCardEspecial(
                                  iconData: Icons.gavel_rounded,
                                  iconColor: Color(0xFF8E24AA),
                                  value: casosJudicializados.toString(),
                                  label: "Casos Judicializados",
                                  backgroundColor: Color(0xFFF3E5F5),
                                ).animate().fadeIn(duration: 500.ms).slideX(begin: -20),
                              ),
                            ],
                          );
                  },
                );
              },
            ),
            const SizedBox(height: 32.0),

            // Lista de casos suspendidos
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                final casosSuspendidos = casosService.casosDisciplinarios
                    .where((caso) => caso.estado == 'Suspendido')
                    .toList();

                return _buildCasosList(
                  context,
                  casosSuspendidos,
                  'Casos en Estado de Suspensión',
                  Icons.pause_circle_outline,
                ).animate().fadeIn(duration: 600.ms).slideY(begin: 20);
              },
            ),
            const SizedBox(height: 24.0),

            // Lista de casos judicializados
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                final casosJudicializados = casosService.casosDisciplinarios
                    .where((caso) => caso.estado == 'Judicializado')
                    .toList();

                return _buildCasosList(
                  context,
                  casosJudicializados,
                  'Casos Judicializados',
                  Icons.gavel_rounded,
                ).animate().fadeIn(duration: 700.ms).slideY(begin: 20);              
              }
            ),
          ],
        ),
      ),
    );
  }
}

// NUEVA CLASE: Pantalla para Resumen Ejecutivo
class ResumenEjecutivoScreen extends StatefulWidget {
  const ResumenEjecutivoScreen({super.key});

  @override
  State<ResumenEjecutivoScreen> createState() => _ResumenEjecutivoScreenAlternativeState();
}

class _ResumenEjecutivoScreenAlternativeState extends State<ResumenEjecutivoScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final casosService = Provider.of<CasosService>(context);

    if (casosService.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (casosService.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Error al cargar datos:\n${casosService.errorMessage}',
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 16),
          ),
        ),
      );
    }

    if (casosService.casosDisciplinarios.isEmpty) {
      return const Center(child: Text('No se encontraron casos para mostrar.'));
    }
    
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Resumen Ejecutivo',
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 28,
                        ),
                      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                      const SizedBox(height: 8.0),
                      Text(
                        'Vista consolidada y métricas estratégicas para la toma de decisiones.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).textTheme.labelSmall?.color,
                          fontSize: 16,
                        ),
                      ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32.0),

            // KPIs Principales
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                final eficiencia = casosService.totalCasos == 0 ? 0 : 
                    ((casosService.casosCerrados / casosService.totalCasos) * 100);
                final tasaCriticalidad = casosService.totalCasos == 0 ? 0 :
                    ((casosService.casosDisciplinarios.where((caso) => caso.estado == 'Judicializado' || caso.estado == 'Suspendido').length / casosService.totalCasos) * 100);
                final provinciasConCasos = casosService.casosDisciplinarios.map((c) => c.provincia).toSet().length;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    bool useSingleColumn = constraints.maxWidth < 750;
                    return useSingleColumn
                        ? Column(
                            children: [
                              _buildKPICard(
                                title: 'Eficiencia en Resolución',
                                value: '${eficiencia.toStringAsFixed(1)}%',
                                subtitle: 'Casos cerrados vs total',
                                icon: Icons.trending_up,
                                color: Colors.green,
                              ).animate().fadeIn(duration: 400.ms).slideY(begin: 20),
                              const SizedBox(height: 16),
                              _buildKPICard(
                                title: 'Tasa de Criticalidad',
                                value: '${tasaCriticalidad.toStringAsFixed(1)}%',
                                subtitle: 'Casos críticos identificados',
                                icon: Icons.warning,
                                color: Colors.orange,
                              ).animate().fadeIn(duration: 500.ms).slideY(begin: 20),
                              const SizedBox(height: 16),
                              _buildKPICard(
                                title: 'Distribución Geográfica',
                                value: provinciasConCasos.toString(),
                                subtitle: 'Provincias con casos',
                                icon: Icons.map,
                                color: Colors.blue,
                              ).animate().fadeIn(duration: 600.ms).slideY(begin: 20),
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: _buildKPICard(
                                  title: 'Eficiencia en Resolución',
                                  value: '${eficiencia.toStringAsFixed(1)}%',
                                  subtitle: 'Casos cerrados vs total',
                                  icon: Icons.trending_up,
                                  color: Colors.green,
                                ).animate().fadeIn(duration: 400.ms).slideX(begin: -20),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildKPICard(
                                  title: 'Tasa de Criticalidad',
                                  value: '${tasaCriticalidad.toStringAsFixed(1)}%',
                                  subtitle: 'Casos críticos identificados',
                                  icon: Icons.warning,
                                  color: Colors.orange,
                                ).animate().fadeIn(duration: 500.ms).slideX(begin: -20),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildKPICard(
                                  title: 'Distribución Geográfica',
                                  value: provinciasConCasos.toString(),
                                  subtitle: 'Provincias con casos',
                                  icon: Icons.map,
                                  color: Colors.blue,
                                ).animate().fadeIn(duration: 600.ms).slideX(begin: -20),
                              ),
                            ],
                          );
                  },
                );
              },
            ),
            const SizedBox(height: 32.0),

            // Gráfico de Barras de KPIs
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                final datos = casosService.getDatosGraficoKPIs();
                return _buildKpiBarChart(context, datos)
                    .animate().fadeIn(duration: 700.ms).slideY(begin: 20);
              },
            ),
            const SizedBox(height: 24.0),

            // Resumen de actividades recientes
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                final casosRecientes = casosService.casosDisciplinarios.take(5).toList();
                return _buildActividadesRecientes(context, casosRecientes)
                    .animate().fadeIn(duration: 800.ms).slideY(begin: 20);
              },
            ),
          ],
        ),
      ),
    );
  }

  // NUEVO: Gráfico de barras para mostrar los KPIs principales
  Widget _buildKpiBarChart(BuildContext context, Map<String, dynamic> datos) {
    final List<String> labels = datos['labels'];
    final List<BarChartGroupData> barGroups = datos['barGroups'];
    final double maxY = datos['maxY'];

    return Container(
      height: 350,
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Resumen de Métricas Clave',
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).primaryColor,
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            'Comparación de los totales de casos por estado.',
            style: TextStyle(
              fontSize: 14.0,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 24.0),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) => Colors.white,
                    tooltipPadding: const EdgeInsets.all(8),
                    tooltipBorder: BorderSide(color: Colors.grey[300]!),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final label = labels[groupIndex];
                      final value = rod.toY.toInt();
                      return BarTooltipItem(
                        '$label\n$value caso${value != 1 ? 's' : ''}',
                        TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (double value, TitleMeta meta) {
                        final index = value.toInt();
                        if (index >= 0 && index < labels.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(labels[index], style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                          );
                        }
                        return const Text('');
                      },
                      reservedSize: 32,
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                  ),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY > 0 ? (maxY / 4).ceilToDouble() : 1,
                ),
                barGroups: barGroups,
                maxY: maxY,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKPICard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Icon(icon, color: color, size: 24.0),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Text(
                  'KPI',
                  style: TextStyle(
                    color: color,
                    fontSize: 10.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          Text(
            value,
            style: TextStyle(
              fontSize: 28.0,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 12.0,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActividadesRecientes(BuildContext context, List<CasoDisciplinario> casos) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: Colors.grey[300]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history, color: Theme.of(context).primaryColor),
              const SizedBox(width: 8.0),
              Text(
                'Actividades Recientes',
                style: TextStyle(
                  fontSize: 18.0,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          if (casos.isEmpty)
            Container(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                children: [
                  Icon(Icons.info_outline, size: 48, color: Colors.grey[400]),
                  const SizedBox(height: 16.0),
                  Text(
                    'No hay actividades recientes',
                    style: TextStyle(
                      fontSize: 16.0,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: casos.map((caso) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 12.0),
                  padding: const EdgeInsets.all(12.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8.0,
                        height: 8.0,
                        decoration: BoxDecoration(
                          color: _getEstadoColor(caso.estado),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Caso ${caso.numeroCaso}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14.0,
                              ),
                            ),
                            const SizedBox(height: 4.0),
                            Text(
                              '${caso.nombreFuncionario} - ${caso.provincia}',
                              style: TextStyle(
                                fontSize: 12.0,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        caso.fechaRegistroFormatted,
                        style: TextStyle(
                          fontSize: 11.0,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Color _getEstadoColor(String estado) {
    switch (estado.toLowerCase()) {
      case 'activo':
        return Colors.blue;
      case 'cerrado':
        return Colors.green;
      case 'suspendido':
        return Colors.orange;
      case 'judicializado':
        return const Color(0xFF8E24AA);
      default:
        return Colors.grey;
    }
  }
}

class _ChartData {
  _ChartData(this.x, this.y);
  final String x;
  final double y;
}

class _MultiSelectDialog extends StatefulWidget {
  final List<String> items;
  final List<String> initialSelectedItems;

  const _MultiSelectDialog({required this.items, required this.initialSelectedItems});

  @override
  State<_MultiSelectDialog> createState() => _MultiSelectDialogState();
}

class _MultiSelectDialogState extends State<_MultiSelectDialog> {
  late List<String> _selectedItems;

  @override
  void initState() {
    super.initState();
    _selectedItems = List<String>.from(widget.initialSelectedItems);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Seleccionar Provincias'),
      content: SingleChildScrollView(
        child: ListBody(
          children: widget.items.map((item) {
            return CheckboxListTile(
              value: _selectedItems.contains(item),
              title: Text(item),
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (isChecked) {
                setState(() {
                  if (isChecked == true) {
                    _selectedItems.add(item);
                  } else {
                    _selectedItems.remove(item);
                  }
                });
              },
            );
          }).toList(),
        ),
      ),
      actions: <Widget>[
        TextButton(
          child: const Text('Cancelar'),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        ElevatedButton(
          child: const Text('Aceptar'),
          onPressed: () {
            Navigator.of(context).pop(_selectedItems);
          },
        ),
      ],
    );
  }
}

// --- PANTALLA PRINCIPAL DEL PANEL DE CONTROL (SIN SECCIÓN DE ANÁLISIS GRÁFICO) ---
class PanelDeControlScreen extends StatefulWidget {
  const PanelDeControlScreen({super.key});

  @override
  State<PanelDeControlScreen> createState() => _PanelDeControlScreenState();
}

class _PanelDeControlScreenState extends State<PanelDeControlScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  // --- ESTADO DEL WIDGET ---
  String _selectedPeriodo = 'Últimos 30 días';

  bool _isSearchFiltersExpanded = false;
  String? _selectedEstadoCaso;
  String? _selectedTipoFalta;
  String? _selectedUnidadOrganizacional;
  String? _selectedSancion;
  String? _selectedProvinciaBusqueda;
  String? _selectedDireccionOperativa;

  final TextEditingController _fechaDesdeController = TextEditingController();
  final TextEditingController _fechaHastaController = TextEditingController();
  final TextEditingController _busquedaGeneralController = TextEditingController();


  bool _isSyncing = false;

  final List<String> _opcionesPeriodo = [
    'Últimos 30 días', 'Últimos 7 días', 'Último trimestre', 'Último año',
  ];

  final List<String> _todasLasProvincias = [
    'Todas',
    'Azua', 'Bahoruco', 'Barahona', 'Dajabón', 'Distrito Nacional', 'Duarte',
    'El Seibo', 'Elías Piña', 'Espaillat', 'Hato Mayor', 'Hermanas Mirabal',
    'Independencia', 'La Altagracia', 'La Romana', 'La Vega', 'María Trinidad Sánchez',
    'Monseñor Nouel', 'Monte Cristi', 'Monte Plata', 'Pedernales', 'Peravia',
    'Puerto Plata', 'Samaná', 'San Cristóbal', 'San José de Ocoa', 'San Juan',
    'San Pedro de Macorís', 'Sánchez Ramírez', 'Santiago', 'Santo Domingo', 'Santiago Rodríguez', 'Valverde',
    'Boca Chica', 'Punta Cana', 'Jarabacoa', 'Constanza', 'Las Terrenas', 'Cabarete'
  ];

  // --- LISTA ACTUALIZADA DE DIRECCIONES OPERATIVAS CON EL ORDEN SOLICITADO ---
  final List<String> _direccionesOperativas = [
    'Dirección Central', 
    'Dirección Norte', 
    'Dirección Sur', 
    'Dirección Este',
    'Dirección Oeste', 
    'Dirección Metropolitana', 
    'Dirección Regional Noroeste',
    'Dirección Regional Suroeste', 
    'Dirección Regional Este', 
    'Dirección Especial',
    'DICRIM', 
    'DIGESTT', 
    'POLITUR'
  ];

  // Estado para KPIs activos
  String? _activeKpiFilter;
  
  // Controladores para el formulario de nuevo caso
  final TextEditingController _nuevoNumeroCasoController = TextEditingController();
  final TextEditingController _nuevoNombreFuncionarioController = TextEditingController();
  final TextEditingController _nuevoNumeroCedulaController = TextEditingController();
  final TextEditingController _nuevoCargoFuncionarioController = TextEditingController();
  final TextEditingController _nuevoUnidadController = TextEditingController();
  final TextEditingController _nuevoFechaController = TextEditingController();
  String? _nuevoTipoFalta;
  String? _nuevoSancion;
  String? _nuevoEstado;
  String? _nuevoProvincia;
  String? _nuevoDireccionOperativa;
  final TextEditingController _nuevoFechaInicioController = TextEditingController();
  final TextEditingController _nuevoFechaCierreController = TextEditingController();
  final TextEditingController _nuevoInvestigadorAsignadoController = TextEditingController();

  // Controladores para edición
  final TextEditingController _editarNumeroCasoController = TextEditingController();
  final TextEditingController _editarNombreFuncionarioController = TextEditingController();
  final TextEditingController _editarNumeroCedulaController = TextEditingController();
  final TextEditingController _editarCargoFuncionarioController = TextEditingController();
  final TextEditingController _editarUnidadController = TextEditingController();
  final TextEditingController _editarFechaController = TextEditingController();
  String? _editarTipoFalta;
  String? _editarSancion;
  String? _editarEstado;
  String? _editarProvincia;
  String? _editarDireccionOperativa;
  final TextEditingController _editarFechaInicioController = TextEditingController();
  final TextEditingController _editarFechaCierreController = TextEditingController();
  final TextEditingController _editarInvestigadorAsignadoController = TextEditingController();
  CasoDisciplinario? _casoEditando;

  // NUEVO: Scroll controller para la tabla
  final ScrollController _verticalScrollController = ScrollController();
  final ScrollController _horizontalScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _generarNumeroCaso();
    
    // Inicializar el servicio con datos - ya no necesitamos datos mock separados
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final casosService = Provider.of<CasosService>(context, listen: false);
      casosService.fetchCasos();
    });
  }

  void _generarNumeroCaso() {
    final casosService = Provider.of<CasosService>(context, listen: false);
    final nextNumber = casosService.casosDisciplinarios.length + 1;
    _nuevoNumeroCasoController.text = 'DISC-2024-${nextNumber.toString().padLeft(4, '0')}';
  }

  @override
  void dispose() {
    _fechaDesdeController.dispose();
    _fechaHastaController.dispose();
    _busquedaGeneralController.dispose();
    _nuevoNumeroCasoController.dispose();
    _nuevoNombreFuncionarioController.dispose();
    _nuevoNumeroCedulaController.dispose();
    _nuevoCargoFuncionarioController.dispose();
    _nuevoUnidadController.dispose();
    _nuevoFechaController.dispose();
    _nuevoFechaInicioController.dispose();
    _nuevoFechaCierreController.dispose();
    _nuevoInvestigadorAsignadoController.dispose();
    _editarNumeroCasoController.dispose();
    _editarNombreFuncionarioController.dispose();
    _editarNumeroCedulaController.dispose();
    _editarCargoFuncionarioController.dispose();
    _editarUnidadController.dispose();
    _editarFechaController.dispose();
    _editarFechaInicioController.dispose();
    _editarFechaCierreController.dispose();
    _editarInvestigadorAsignadoController.dispose();
    _verticalScrollController.dispose();
    _horizontalScrollController.dispose();
    super.dispose();
  }

  // --- FILTRADO DE CASOS (USANDO SERVICIO) ---
  List<CasoDisciplinario> get _filteredCasos {
    final casosService = Provider.of<CasosService>(context, listen: true);
    List<CasoDisciplinario> filtered = List.from(casosService.casosDisciplinarios);

    // Aplicar filtro de KPI si está activo
    if (_activeKpiFilter != null) {
      switch (_activeKpiFilter) {
        case 'total':
          break;
        case 'activos':
          filtered = filtered.where((caso) => caso.estado == 'Activo').toList();
          break;
        case 'suspendidos':
          filtered = filtered.where((caso) => caso.estado == 'Suspendido').toList();
          break;
        case 'cerrados':
          filtered = filtered.where((caso) => caso.estado == 'Cerrado').toList();
          break;
        case 'judicializados':
          filtered = filtered.where((caso) => caso.estado == 'Judicializado').toList();
          break;
      }
    }

    // CAMBIO: Filtro por provincia (dropdown simple)
    if (casosService.provinciasFiltro.isNotEmpty && !casosService.provinciasFiltro.contains('Todas')) {
      filtered = filtered.where((caso) => casosService.provinciasFiltro.contains(caso.provincia)).toList();
    }

    // Aplicar filtros de búsqueda
    if (_busquedaGeneralController.text.isNotEmpty) {
      final searchTerm = _busquedaGeneralController.text.toLowerCase();
      filtered = filtered.where((caso) =>
          caso.numeroCaso.toLowerCase().contains(searchTerm) ||
          caso.nombreFuncionario.toLowerCase().contains(searchTerm) ||
          (caso.numeroCedula ?? '').toLowerCase().contains(searchTerm) ||
          caso.cargoFuncionario.toLowerCase().contains(searchTerm) ||
          caso.unidad.toLowerCase().contains(searchTerm) ||
          caso.provincia.toLowerCase().contains(searchTerm) ||
          caso.direccionOperativa.toLowerCase().contains(searchTerm)).toList();
    }

    // Aplicar filtros de dropdown - SOLO ESTADOS VÁLIDOS
    if (_selectedEstadoCaso != null && _selectedEstadoCaso!.isNotEmpty) {
      filtered = filtered.where((caso) => caso.estado == _selectedEstadoCaso).toList();
    }
    if (_selectedTipoFalta != null && _selectedTipoFalta!.isNotEmpty) {
      filtered = filtered.where((caso) => caso.tipoFalta == _selectedTipoFalta).toList();
    }
    if (_selectedUnidadOrganizacional != null && _selectedUnidadOrganizacional!.isNotEmpty) {
      filtered = filtered.where((caso) => caso.unidad == _selectedUnidadOrganizacional).toList();
    }
    if (_selectedSancion != null && _selectedSancion!.isNotEmpty) {
      filtered = filtered.where((caso) => caso.sancion == _selectedSancion).toList();
    }
    if (_selectedProvinciaBusqueda != null && _selectedProvinciaBusqueda!.isNotEmpty) {
      filtered = filtered.where((caso) => caso.provincia == _selectedProvinciaBusqueda).toList();
    }
    if (_selectedDireccionOperativa != null && _selectedDireccionOperativa!.isNotEmpty) {
      filtered = filtered.where((caso) => caso.direccionOperativa == _selectedDireccionOperativa).toList();
    }

    return filtered;
  }

  // --- CÁLCULO DE KPIs (SINCRONIZADOS CON EL SERVICIO) ---
  int get _totalCasos {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.totalCasos;
  }
  
  int get _casosActivos {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.casosActivos;
  }
  
  int get _casosSuspendidos {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.casosSuspendidos;
  }
  
  int get _casosCerrados {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.casosCerrados;
  }

  int get _casosJudicializados {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.casosJudicializados;
  }

  // --- TENDENCIAS DESDE EL SERVICIO ---
  String get _tendenciaTotalCasos {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.tendenciaTotalCasos;
  }
  
  String get _tendenciaCasosActivos {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.tendenciaCasosActivos;
  }
  
  String get _tendenciaCasosSuspendidos {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.tendenciaCasosSuspendidos;
  }
  
  String get _tendenciaCasosCerrados {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.tendenciaCasosCerrados;
  }

  String get _tendenciaCasosJudicializados {
    final casosService = Provider.of<CasosService>(context, listen: true);
    return casosService.tendenciaCasosJudicializados;
  }

  // --- INTERACCIÓN CON KPIs ---
  void _handleKpiTap(String kpiType) {
    setState(() {
      if (_activeKpiFilter == kpiType) {
        _activeKpiFilter = null;
      } else {
        _activeKpiFilter = kpiType;
      }
    });
  }

  // --- OPERACIONES CRUD ---

  // CREAR - Agregar nuevo caso
  void _mostrarModalNuevoCaso() {
    _nuevoNumeroCasoController.clear();
    _nuevoNombreFuncionarioController.clear();
    _nuevoNumeroCedulaController.clear();
    _nuevoCargoFuncionarioController.clear();
    _nuevoUnidadController.clear();
    _nuevoFechaController.clear();
    _nuevoTipoFalta = null;
    _nuevoSancion = null;
    _nuevoEstado = null;
    _nuevoProvincia = null;
    _nuevoDireccionOperativa = null;
    _nuevoFechaInicioController.clear();
    _nuevoFechaCierreController.clear();
    _nuevoInvestigadorAsignadoController.clear();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Crear Nuevo Caso Disciplinario'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildFormField('Número de Caso', _nuevoNumeroCasoController),
                    const SizedBox(height: 12),
                    _buildFormField('Nombre del Funcionario', _nuevoNombreFuncionarioController),
                    const SizedBox(height: 12),
                    _buildFormField('Número de Cédula', _nuevoNumeroCedulaController),
                    const SizedBox(height: 12),
                    _buildFormField('Cargo del Funcionario', _nuevoCargoFuncionarioController),
                    const SizedBox(height: 12),
                    _buildFormField('Unidad/Departamento', _nuevoUnidadController),
                    const SizedBox(height: 12),
                    // NUEVO: Campo Provincia (obligatorio)
                    _buildDropdownFormField('Provincia *', _nuevoProvincia, _todasLasProvincias.where((p) => p != 'Todas').toList(), (value) {
                      setState(() => _nuevoProvincia = value);
                    }),
                    const SizedBox(height: 12),
                    _buildDropdownFormField('Gravedad de la Falta', _nuevoTipoFalta, ['Muy Grave', 'Grave', 'Leve'], (value) {
                      setState(() => _nuevoTipoFalta = value);
                    }),
                    const SizedBox(height: 12),
                    _buildDropdownFormField('Sanción', _nuevoSancion, ['Amonestación', 'Suspensión', 'Destitución', 'No medida'], (value) {
                      setState(() => _nuevoSancion = value);
                    }),
                    const SizedBox(height: 12),
                    // NUEVO: Campo Dirección Operativa (obligatorio) con opciones institucionales
                    _buildDropdownFormField('Dirección Operativa *', _nuevoDireccionOperativa, _direccionesOperativas, (value) {
                      setState(() => _nuevoDireccionOperativa = value);
                    }),
                    const SizedBox(height: 12),
                    // CUATRO ESTADOS VÁLIDOS (incluyendo Judicializado)
                    _buildDropdownFormField('Estado', _nuevoEstado, ['Activo', 'Suspendido', 'Cerrado', 'Judicializado'], (value) {
                      setState(() => _nuevoEstado = value);
                    }),
                    const SizedBox(height: 12),
                    _buildDateField('Fecha del Caso', _nuevoFechaController, context),
                    const SizedBox(height: 12),
                    _buildDateField('Fecha de Inicio', _nuevoFechaInicioController, context),
                    const SizedBox(height: 12),
                    _buildFormField('Investigador Asignado', _nuevoInvestigadorAsignadoController),
                    const SizedBox(height: 12),
                    _buildDateField('Fecha de Cierre', _nuevoFechaCierreController, context),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: _crearNuevoCaso,
                  child: const Text('Crear Caso'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _crearNuevoCaso() async {
    if (_nuevoNumeroCasoController.text.isEmpty ||
        _nuevoNombreFuncionarioController.text.isEmpty ||
        _nuevoCargoFuncionarioController.text.isEmpty ||
        _nuevoUnidadController.text.isEmpty ||
        _nuevoTipoFalta == null ||
        _nuevoSancion == null ||
        _nuevoEstado == null ||
        _nuevoFechaController.text.isEmpty ||
        _nuevoProvincia == null || // NUEVO: Validar campo obligatorio
        _nuevoDireccionOperativa == null) { // NUEVO: Validar campo obligatorio
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, complete todos los campos requeridos (incluyendo Provincia y Dirección Operativa)')),
      );
      return;
    }

    // VERIFICACIÓN DE DUPLICADOS
    final numeroCaso = _nuevoNumeroCasoController.text;
    try {
      final response = await Supabase.instance.client
        .from('casos_disciplinarios')
        .select('id')
        .eq('numero_caso', numeroCaso)
        .limit(1);

      if (response.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: El "Número de Caso" ya existe.'), backgroundColor: Colors.red),
        );
        return; // Abortar si ya existe
      }
    } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al verificar el caso: $e'), backgroundColor: Colors.red),
        );
        return;
    }
    // FIN DE LA VERIFICACIÓN

    final nuevoCaso = CasoDisciplinario(
      numeroCaso: _nuevoNumeroCasoController.text,
      nombreFuncionario: _nuevoNombreFuncionarioController.text,
      numeroCedula: _nuevoNumeroCedulaController.text,
      cargoFuncionario: _nuevoCargoFuncionarioController.text,
      unidad: _nuevoUnidadController.text,
      tipoFalta: _nuevoTipoFalta!,
      sancion: _nuevoSancion!,
      estado: _nuevoEstado!,
      fechaRegistro: DateFormat('dd/MM/yyyy').parse(_nuevoFechaController.text),
      provincia: _nuevoProvincia!,
      direccionOperativa: _nuevoDireccionOperativa!,
      fechaInicio: _nuevoFechaInicioController.text.isNotEmpty ? DateFormat('dd/MM/yyyy').parse(_nuevoFechaInicioController.text) : null,
      fechaCierre: _nuevoFechaCierreController.text.isNotEmpty ? DateFormat('dd/MM/yyyy').parse(_nuevoFechaCierreController.text) : null,
      investigadorAsignado: _nuevoInvestigadorAsignadoController.text,
    );

    try {
      final casosService = Provider.of<CasosService>(context, listen: false);
      await casosService.addCaso(nuevoCaso);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caso creado exitosamente')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al crear el caso: $e')),
      );
    }
  }

  // ACTUALIZAR - Editar caso existente
  void _mostrarModalEdicion(CasoDisciplinario caso) {
    _casoEditando = caso;
    _editarNumeroCasoController.text = caso.numeroCaso;
    _editarNombreFuncionarioController.text = caso.nombreFuncionario;
    _editarNumeroCedulaController.text = caso.numeroCedula ?? '';
    _editarCargoFuncionarioController.text = caso.cargoFuncionario;
    _editarUnidadController.text = caso.unidad;
    _editarTipoFalta = caso.tipoFalta;
    _editarSancion = caso.sancion;
    _editarEstado = caso.estado;
    _editarFechaController.text = caso.fechaRegistroFormatted;
    _editarProvincia = caso.provincia;
    _editarDireccionOperativa = caso.direccionOperativa;
    _editarFechaInicioController.text = caso.fechaInicioFormatted;
    _editarFechaCierreController.text = caso.fechaCierreFormatted;
    _editarInvestigadorAsignadoController.text = caso.investigadorAsignado ?? '';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Editar Caso Disciplinario'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildFormField('Número de Caso', _editarNumeroCasoController),
                    const SizedBox(height: 12),
                    _buildFormField('Nombre del Funcionario', _editarNombreFuncionarioController),
                    const SizedBox(height: 12),
                    _buildFormField('Número de Cédula', _editarNumeroCedulaController),
                    const SizedBox(height: 12),
                    _buildFormField('Cargo del Funcionario', _editarCargoFuncionarioController),
                    const SizedBox(height: 12),
                    _buildFormField('Unidad/Departamento', _editarUnidadController),
                    const SizedBox(height: 12),
                    // NUEVO: Campo Provincia (obligatorio)
                    _buildDropdownFormField('Provincia *', _editarProvincia, _todasLasProvincias.where((p) => p != 'Todas').toList(), (value) {
                      setState(() => _editarProvincia = value);
                    }),
                    const SizedBox(height: 12),
                    _buildDropdownFormField('Gravedad de la Falta', _editarTipoFalta, ['Muy Grave', 'Grave', 'Leve'], (value) {
                      setState(() => _editarTipoFalta = value);
                    }),
                    const SizedBox(height: 12),
                    _buildDropdownFormField('Sanción', _editarSancion, ['Amonestación', 'Suspensión', 'Destitución', 'No medida'], (value) {
                      setState(() => _editarSancion = value);
                    }),
                    const SizedBox(height: 12),
                    // NUEVO: Campo Dirección Operativa (obligatorio) con opciones institucionales
                    _buildDropdownFormField('Dirección Operativa *', _editarDireccionOperativa, _direccionesOperativas, (value) {
                      setState(() => _editarDireccionOperativa = value);
                    }),
                    const SizedBox(height: 12),
                    // CUATRO ESTADOS VÁLIDOS (incluyendo Judicializado)
                    _buildDropdownFormField('Estado', _editarEstado, ['Activo', 'Suspendido', 'Cerrado', 'Judicializado'], (value) {
                      setState(() => _editarEstado = value);
                    }),
                    const SizedBox(height: 12),
                    _buildDateField('Fecha del Caso', _editarFechaController, context),
                    const SizedBox(height: 12),
                    _buildDateField('Fecha de Inicio', _editarFechaInicioController, context),
                    const SizedBox(height: 12),
                    _buildFormField('Investigador Asignado', _editarInvestigadorAsignadoController),
                    const SizedBox(height: 12),
                    _buildDateField('Fecha de Cierre', _editarFechaCierreController, context),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: _actualizarCaso,
                  child: const Text('Guardar Cambios'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _actualizarCaso() async {
    if (_casoEditando == null) return;

    // --- VALIDACIÓN DE DUPLICADOS ---
    final nuevoNumeroCaso = _editarNumeroCasoController.text;
    if (nuevoNumeroCaso != _casoEditando!.numeroCaso) {
      try {
        final response = await Supabase.instance.client
          .from('casos_disciplinarios')
          .select('id')
          .eq('numero_caso', nuevoNumeroCaso)
          .limit(1);

        if (response.isNotEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error: El nuevo "Número de Caso" ya existe en otro registro.'), backgroundColor: Colors.red),
          );
          return; // Abortar si ya existe
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al verificar el número de caso: $e'), backgroundColor: Colors.red),
        );
        return;
      }
    }
    // --- FIN DE LA VALIDACIÓN ---

    if (_editarNombreFuncionarioController.text.isEmpty ||
        _editarCargoFuncionarioController.text.isEmpty ||
        _editarUnidadController.text.isEmpty ||
        _editarTipoFalta == null ||
        _editarSancion == null ||
        _editarEstado == null ||
        _editarFechaController.text.isEmpty ||
        _editarProvincia == null || // NUEVO: Validar campo obligatorio
        _editarDireccionOperativa == null) { // NUEVO: Validar campo obligatorio
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, complete todos los campos requeridos (incluyendo Provincia y Dirección Operativa)')),
      );
      return;
    }

    final casoActualizado = _casoEditando!.copyWith(
      numeroCaso: _editarNumeroCasoController.text, // USAR EL NUEVO VALOR
      nombreFuncionario: _editarNombreFuncionarioController.text,
      numeroCedula: _editarNumeroCedulaController.text,
      cargoFuncionario: _editarCargoFuncionarioController.text,
      unidad: _editarUnidadController.text,
      tipoFalta: _editarTipoFalta,
      sancion: _editarSancion,
      estado: _editarEstado,
      fechaRegistro: DateFormat('dd/MM/yyyy').parse(_editarFechaController.text), // CORREGIDO: usar fechaRegistro
      provincia: _editarProvincia,
      direccionOperativa: _editarDireccionOperativa,
      fechaInicio: _editarFechaInicioController.text.isNotEmpty ? DateFormat('dd/MM/yyyy').parse(_editarFechaInicioController.text) : null,
      fechaCierre: _editarFechaCierreController.text.isNotEmpty ? DateFormat('dd/MM/yyyy').parse(_editarFechaCierreController.text) : null,
      investigadorAsignado: _editarInvestigadorAsignadoController.text,
    );

    final casosService = Provider.of<CasosService>(context, listen: false);
    try {
      await casosService.actualizarCasoPanel(casoActualizado);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Caso actualizado exitosamente')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al actualizar el caso: $e')),
      );
    }
  }

  // ELIMINAR - Botón refactorizado para eliminación local
  void _mostrarConfirmacionEliminacion(BuildContext context, CasoDisciplinario caso) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmar Eliminación'),
          content: Text('¿Está seguro de que desea eliminar el caso ${caso.numeroCaso}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.of(context).pop();
                _eliminarCasoLocal(context, caso);
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  // NUEVO MÉTODO REFACTORIZADO: Eliminación local encapsulada
  void _eliminarCasoLocal(BuildContext context, CasoDisciplinario caso) {
    final casosService = Provider.of<CasosService>(context, listen: false);
    
    // Solo eliminación local sin operaciones en Supabase
    casosService.eliminarCasoLocal(caso.numeroCaso);
    
    // Mostrar confirmación
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Caso ${caso.numeroCaso} eliminado localmente'),
        backgroundColor: Colors.green,
      ),
    );
  }

  // NUEVO: Función de sincronización mejorada
  Future<void> _sincronizarConSupabase() async {
    setState(() {
      _isSyncing = true;
    });
    
    try {
      final casosService = Provider.of<CasosService>(context, listen: false);
      await casosService.fetchCasos(); // Esto ahora solo carga casos activos
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Datos actualizados'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al sincronizar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSyncing = false;
        });
      }
    }
  }

  // --- WIDGETS REUTILIZABLES PARA FORMULARIOS ---
  Widget _buildFormField(String label, TextEditingController controller, {bool readOnly = false, TextInputType? keyboardType}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          readOnly: readOnly,
          keyboardType: keyboardType,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownFormField(String label, String? value, List<String> items, ValueChanged<String?> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        DropdownButtonFormField<String>(
          initialValue: value,
          items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
          onChanged: onChanged,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField(String label, TextEditingController controller, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        TextFormField(
          controller: controller,
          readOnly: true,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            suffixIcon: Icon(Icons.calendar_today),
          ),
          onTap: () async {
            final DateTime? picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now(),
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
            );
            if (picked != null) {
              controller.text = "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
            }
          },
        ),
      ],
    );
  }

  // --- LÓGICA DE COLOR PARA LOS ESTADOS DE CASO ---
  Color _getBadgeColor(String estado) {
    switch (estado.toLowerCase()) {
      case 'activo':
        return Colors.blue[400]!;
      case 'cerrado':
        return Colors.green[400]!;
      case 'suspendido':
        return Colors.orange[400]!;
      case 'judicializado':
        return Color(0xFF8E24AA); // Púrpura distintivo
      default:
        return Colors.grey[400]!;
    }
  }

  // --- LÓGICA DE COLOR PARA LA GRAVEDAD DE LA FALTA ---
  Color _getGravedadColor(String gravedad) {
    switch (gravedad.toLowerCase()) {
      case 'muy grave':
        return Colors.red[400]!;
      case 'grave':
        return Colors.orange[400]!;
      case 'leve':
        return Colors.green[400]!;
      default:
        return Colors.grey[400]!;
    }
  }

  // --- LÓGICA DE COLOR PARA LAS SANCIONES ---
  Color _getSancionColor(String sancion) {
    switch (sancion.toLowerCase()) {
      case 'amonestación':
        return Colors.blue[50]!;
      case 'suspensión':
        return Colors.yellow[50]!;
      case 'destitución':
        return Colors.pink[50]!;
      case 'no medida':
        return Colors.grey[50]!;
      default:
        return Colors.grey[50]!;
    }
  }

  Color _getSancionTextColor(String sancion) {
    switch (sancion.toLowerCase()) {
      case 'amonestación':
        return Colors.blue[800]!;
      case 'suspensión':
        return Colors.orange[800]!;
      case 'destitución':
        return Colors.red[800]!;
      case 'no medida':
        return Colors.grey[600]!;
      default:
        return Colors.grey[600]!;
    }
  }

  Color _getSancionBorderColor(String sancion) {
    switch (sancion.toLowerCase()) {
      case 'amonestación':
        return Colors.blue[100]!;
      case 'suspensión':
        return Colors.yellow[100]!;
      case 'destitución':
        return Colors.pink[100]!;
      case 'no medida':
        return Colors.grey[300]!;
      default:
        return Colors.grey[300]!;
    }
  }

  // NUEVO: Método para obtener icono de gravedad
  Widget _getGravedadIcon(String gravedad) {
    switch (gravedad.toLowerCase()) {
      case 'muy grave':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning, color: Colors.white, size: 14),
            SizedBox(width: 4),
            Text('Muy Grave', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        );
      case 'grave':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: Colors.white, size: 14),
            SizedBox(width: 4),
            Text('Grave', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        );
      case 'leve':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline, color: Colors.white, size: 14),
            SizedBox(width: 4),
            Text('Leve', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        );
      default:
        return Text(gravedad, style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold));
    }
  }

  void _mostrarModalDetalles(BuildContext context, CasoDisciplinario caso) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Detalles del Caso: ${caso.numeroCaso}'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildDetailRow('Funcionario:', caso.nombreFuncionario),
                _buildDetailRow('Cargo:', caso.cargoFuncionario),
                _buildDetailRow('Unidad:', caso.unidad),
                _buildDetailRow('Provincia:', caso.provincia),
                _buildDetailRow('Gravedad de la Falta:', caso.tipoFalta),
                _buildDetailRow('Sanción:', caso.sancion),
                _buildDetailRow('Dirección Operativa:', caso.direccionOperativa),
                _buildDetailRow('Estado:', caso.estado),
                _buildDetailRow('Fecha:', caso.fechaRegistroFormatted), // CORREGIDO
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    super.build(context);

    const double verticalSpacing = 24.0;
    const double horizontalFilterSpacing = 16.0;

    // CUATRO ESTADOS VÁLIDOS (incluyendo Judicializado)
    final List<String> estadosValidos = ['Activo', 'Suspendido', 'Cerrado', 'Judicializados'];
    final List<String> dummyTipoFaltaOptions = ['Muy Grave', 'Grave', 'Leve'];
    final List<String> dummyUnidadOptions = ['Dirección General', 'Preventiva', 'Dicrim', 'Legal', 'Recursos Humanos', 'Digest', 'Politur', '', 'Apoyo Administrativo', 'otros'];
    final List<String> dummySancionOptions = ['Amonestación', 'Suspensión', 'Destitución', 'No medida'];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(verticalSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8.0),
                      child: Text('Período:', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                    ).animate().fadeIn(duration: 300.ms),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedPeriodo,
                      items: _opcionesPeriodo.map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                      onChanged: (String? newValue) {
                        if (newValue != null) {
                          setState(() {
                            _selectedPeriodo = newValue;
                          });
                        }
                      },
                      decoration: const InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                      ),
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 10),
                  ],
                ),
              ),
              const SizedBox(width: horizontalFilterSpacing),
              // CAMBIO: Dropdown de Provincias con estilo uniforme
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8.0),
                      child: Text('Provincias:', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                    ).animate().fadeIn(duration: 300.ms),
                    Consumer<CasosService>(
                      builder: (context, casosService, child) {
                        return DropdownButtonFormField<String>(
                          initialValue: casosService.provinciasFiltro.isEmpty ? 'Todas' : casosService.provinciasFiltro.first,
                          items: _todasLasProvincias.map((provincia) {
                            return DropdownMenuItem(
                              value: provincia,
                              child: Text(provincia),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            if (newValue == null || newValue == 'Todas') {
                              casosService.setProvinciasFiltro([]);
                            } else {
                              casosService.setProvinciasFiltro([newValue]);
                            }
                          },
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                          ),
                        ).animate().fadeIn(duration: 400.ms).slideY(begin: 10);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
            const SizedBox(height: verticalSpacing * 1.5),
          
          // ENCABEZADO CON ANIMACIÓN
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Gestión de Casos',
                    style: TextStyle(
                      fontSize: 26.0,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Monitoreo integral de casos disciplinarios y métricas de rendimiento.',
                    style: TextStyle(fontSize: 16.0, color: Colors.grey),
                  ),
                ],
              ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1),
              Row(
                children: [

                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Nuevo Caso'),
                    onPressed: _mostrarModalNuevoCaso,
                  ),
                ],
              )
            ],
          ),
          const SizedBox(height: verticalSpacing * 1.5),
          
          // TARJETAS DE MÉTRICAS CON ANIMACIONES ESCALONADAS
          LayoutBuilder(
            builder: (context, constraints) {
              bool useSingleColumnLayout = constraints.maxWidth < 750;
              return useSingleColumnLayout
                  ? Column(
                      children: [
                        // NUEVA MÉTRICA: Total de Casos
                        _buildInteractiveMetricCard(
                          iconData: Icons.assignment_outlined,
                          iconColor: Color(0xFF003366),
                          value: _totalCasos.toString(),
                          label: "Total de Casos",
                          trendPercentage: _tendenciaTotalCasos,
                          isPositiveTrend: _tendenciaTotalCasos.startsWith('+'),
                          backgroundColor: Color(0xFFE3F2FD),
                          isActive: _activeKpiFilter == 'total',
                          onTap: () => _handleKpiTap('total'),
                        ).animate().fadeIn(duration: 400.ms).slideY(begin: 20),
                        SizedBox(height: 16),
                        _buildInteractiveMetricCard(
                          iconData: Icons.work_outline,
                          iconColor: Colors.orangeAccent,
                          value: _casosActivos.toString(),
                          label: "Casos Activos",
                          trendPercentage: _tendenciaCasosActivos,
                          isPositiveTrend: _tendenciaCasosActivos.startsWith('+'),
                          backgroundColor: Color(0xFFFFF3E0),
                          isActive: _activeKpiFilter == 'activos',
                          onTap: () => _handleKpiTap('activos'),
                        ).animate().fadeIn(duration: 500.ms).slideY(begin: 20),
                        SizedBox(height: 16),
                        // NUEVA MÉTRICA: Casos Suspendidos
                        _buildInteractiveMetricCard(
                          iconData: Icons.pause_circle_outline,
                          iconColor: Color(0xFFFF9800),
                          value: _casosSuspendidos.toString(),
                          label: "Casos Suspendidos",
                          trendPercentage: _tendenciaCasosSuspendidos,
                          isPositiveTrend: _tendenciaCasosSuspendidos.startsWith('+'),
                          backgroundColor: Color(0xFFFFF3E0),
                          isActive: _activeKpiFilter == 'suspendidos',
                          onTap: () => _handleKpiTap('suspendidos'),
                        ).animate().fadeIn(duration: 550.ms).slideY(begin: 20),
                        SizedBox(height: 16),
                        _buildInteractiveMetricCard(
                          iconData: Icons.check_circle_outlined,
                          iconColor: Colors.green,
                          value: _casosCerrados.toString(),
                          label: "Casos Cerrados",
                          trendPercentage: _tendenciaCasosCerrados,
                          isPositiveTrend: _tendenciaCasosCerrados.startsWith('+'),
                          backgroundColor: Color(0xFFE8F5E9),
                          isActive: _activeKpiFilter == 'cerrados',
                          onTap: () => _handleKpiTap('cerrados'),
                        ).animate().fadeIn(duration: 600.ms).slideY(begin: 20),
                        SizedBox(height: 16),
                        // NUEVA MÉTRICA: Casos Judicializados
                        _buildInteractiveMetricCard(
                          iconData: Icons.gavel_rounded,
                          iconColor: Color(0xFF8E24AA),
                          value: _casosJudicializados.toString(),
                          label: "Casos Judicializados",
                          trendPercentage: _tendenciaCasosJudicializados,
                          isPositiveTrend: _tendenciaCasosJudicializados.startsWith('+'),
                          backgroundColor: Color(0xFFF3E5F5),
                          isActive: _activeKpiFilter == 'judicializados',
                          onTap: () => _handleKpiTap('judicializados'),
                        ).animate().fadeIn(duration: 650.ms).slideY(begin: 20),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // NUEVA MÉTRICA: Total de Casos
                        Expanded(
                          child: _buildInteractiveMetricCard(
                            iconData: Icons.assignment_outlined,
                            iconColor: Color(0xFF003366),
                            value: _totalCasos.toString(),
                            label: "Total de Casos",
                            trendPercentage: _tendenciaTotalCasos,
                            isPositiveTrend: _tendenciaTotalCasos.startsWith('+'),
                            backgroundColor: Color(0xFFE3F2FD),
                            isActive: _activeKpiFilter == 'total',
                            onTap: () => _handleKpiTap('total'),
                          ).animate().fadeIn(duration: 400.ms).slideX(begin: -20),
                        ),
                        const SizedBox(width: horizontalFilterSpacing),
                        Expanded(
                          child: _buildInteractiveMetricCard(
                            iconData: Icons.work_outline,
                            iconColor: Colors.orangeAccent,
                            value: _casosActivos.toString(),
                            label: "Casos Activos",
                            trendPercentage: _tendenciaCasosActivos,
                            isPositiveTrend: _tendenciaCasosActivos.startsWith('+'),
                            backgroundColor: Color(0xFFFFF3E0),
                            isActive: _activeKpiFilter == 'activos',
                            onTap: () => _handleKpiTap('activos'),
                          ).animate().fadeIn(duration: 500.ms).slideX(begin: -20),
                        ),
                        const SizedBox(width: horizontalFilterSpacing),
                        // NUEVA MÉTRICA: Casos Suspendidos
                        Expanded(
                          child: _buildInteractiveMetricCard(
                            iconData: Icons.pause_circle_outline,
                            iconColor: Color(0xFFFF9800),
                            value: _casosSuspendidos.toString(),
                            label: "Casos Suspendidos",
                            trendPercentage: _tendenciaCasosSuspendidos,
                            isPositiveTrend: _tendenciaCasosSuspendidos.startsWith('+'),
                            backgroundColor: Color(0xFFFFF3E0),
                            isActive: _activeKpiFilter == 'suspendidos',
                            onTap: () => _handleKpiTap('suspendidos'),
                          ).animate().fadeIn(duration: 550.ms).slideX(begin: -20),
                        ),
                        const SizedBox(width: horizontalFilterSpacing),
                        Expanded(
                          child: _buildInteractiveMetricCard(
                            iconData: Icons.check_circle_outlined,
                            iconColor: Colors.green,
                            value: _casosCerrados.toString(),
                            label: "Casos Cerrados",
                            trendPercentage: _tendenciaCasosCerrados,
                            isPositiveTrend: _tendenciaCasosCerrados.startsWith('+'),
                            backgroundColor: Color(0xFFE8F5E9),
                            isActive: _activeKpiFilter == 'cerrados',
                            onTap: () => _handleKpiTap('cerrados'),
                          ).animate().fadeIn(duration: 600.ms).slideX(begin: -20),
                        ),
                        const SizedBox(width: horizontalFilterSpacing),
                        // NUEVA MÉTRICA: Casos Judicializados
                        Expanded(
                          child: _buildInteractiveMetricCard(
                            iconData: Icons.gavel_rounded,
                            iconColor: Color(0xFF8E24AA),
                            value: _casosJudicializados.toString(),
                            label: "Casos Judicializados",
                            trendPercentage: _tendenciaCasosJudicializados,
                            isPositiveTrend: _tendenciaCasosJudicializados.startsWith('+'),
                            backgroundColor: Color(0xFFF3E5F5),
                            isActive: _activeKpiFilter == 'judicializados',
                            onTap: () => _handleKpiTap('judicializados'),
                          ).animate().fadeIn(duration: 650.ms).slideX(begin: -20),
                        ),
                      ],
                    );
            },
          ),
          const SizedBox(height: verticalSpacing * 1.5),

          // FILTROS DE BÚSQUEDA EXPANDIBLES CON ANIMACIÓN
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: Colors.grey[300]!),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      _isSearchFiltersExpanded = !_isSearchFiltersExpanded;
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.filter_alt_outlined, color: Theme.of(context).primaryColor, size: 22),
                            const SizedBox(width: 8.0),
                            Text(
                              'Filtros de Búsqueda',
                              style: TextStyle(
                                color: Theme.of(context).primaryColor,
                                fontSize: 18.0,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              _isSearchFiltersExpanded ? 'Contraer' : 'Expandir',
                              style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.w500),
                            ),
                            const SizedBox(width: 4.0),
                            Icon(
                              _isSearchFiltersExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                              color: Theme.of(context).primaryColor,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: _isSearchFiltersExpanded 
                      ? Padding(
                          padding: const EdgeInsets.only(top: 12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildDropdownFormField('Estado del Caso', _selectedEstadoCaso, estadosValidos, (val) {
                                      setState(() => _selectedEstadoCaso = val);
                                    }),
                                  ),
                                  const SizedBox(width: horizontalFilterSpacing),
                                  Expanded(
                                    child: _buildDropdownFormField('Gravedad de la Falta', _selectedTipoFalta, dummyTipoFaltaOptions, (val) {
                                      setState(() => _selectedTipoFalta = val);
                                    }),
                                  ),
                                  const SizedBox(width: horizontalFilterSpacing),
                                  Expanded(
                                    child: _buildDropdownFormField('Unidad Organizacional', _selectedUnidadOrganizacional, dummyUnidadOptions, (val) {
                                      setState(() => _selectedUnidadOrganizacional = val);
                                    }),
                                  ),
                                  const SizedBox(width: horizontalFilterSpacing),
                                  Expanded(
                                    child: _buildDropdownFormField('Sanción', _selectedSancion, dummySancionOptions, (val) {
                                      setState(() => _selectedSancion = val);
                                    }),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: _buildDropdownFormField('Provincia', _selectedProvinciaBusqueda, _todasLasProvincias.where((p) => p != 'Todas').toList(), (val) {
                                      setState(() => _selectedProvinciaBusqueda = val);
                                    }),
                                  ),
                                  const SizedBox(width: horizontalFilterSpacing),
                                  Expanded(
                                    flex: 2,
                                    child: _buildDropdownFormField('Dirección Operativa', _selectedDireccionOperativa, _direccionesOperativas, (val) {
                                      setState(() => _selectedDireccionOperativa = val);
                                    }),
                                  ),
                                  const SizedBox(width: horizontalFilterSpacing),
                                  Expanded(
                                    flex: 1,
                                    child: _buildDateField('Fecha Desde', _fechaDesdeController, context),
                                  ),
                                  const SizedBox(width: horizontalFilterSpacing),
                                  Expanded(
                                    flex: 1,
                                    child: _buildDateField('Fecha Hasta', _fechaHastaController, context),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text('Búsqueda General', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14, color: Colors.grey[700])),
                              const SizedBox(height: 8.0),
                              TextFormField(
                                controller: _busquedaGeneralController,
                                decoration: const InputDecoration(
                                  hintText: 'Buscar por número de caso, nombre del funcionario, descripción...', 
                                  suffixIcon: Icon(Icons.search, color: Colors.grey),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                                ),
                                onChanged: (value) {
                                  setState(() {});
                                },
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () {
                                      setState(() {
                                        _selectedEstadoCaso = null;
                                        _selectedTipoFalta = null;
                                        _selectedUnidadOrganizacional = null;
                                        _selectedSancion = null;
                                        _selectedProvinciaBusqueda = null;
                                        _selectedDireccionOperativa = null;
                                        _fechaDesdeController.clear();
                                        _fechaHastaController.clear();
                                        _busquedaGeneralController.clear();
                                        _activeKpiFilter = null;
                                        final casosService = Provider.of<CasosService>(context, listen: false);
                                        casosService.setProvinciasFiltro([]);
                                      });
                                    },
                                    child: const Text('Limpiar Filtros'),
                                  ),
                                  const SizedBox(width: 12),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.search, size: 18),
                                    label: const Text('Buscar'),
                                    onPressed: () {
                                      setState(() {});
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ).animate().fadeIn().slideY(begin: 10),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ).animate().fadeIn(duration: 800.ms),
          const SizedBox(height: verticalSpacing),

          // TABLA DE CASOS CON ANIMACIONES EN LAS FILAS
          Text(
            'Registro de Casos Disciplinarios',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87),
          ).animate().fadeIn(duration: 400.ms),
          const SizedBox(height: 8),
          Consumer<CasosService>(
            builder: (context, casosService, child) {
              return Text(
                'Mostrando ${_filteredCasos.length} de ${casosService.casosDisciplinarios.length} casos registrados',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ).animate().fadeIn(duration: 500.ms);
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(color: Colors.grey[300]!),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  spreadRadius: 1,
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Consumer<CasosService>(
                      builder: (context, casosService, child) {
                        return Text(
                          'Casos Disciplinarios (${_filteredCasos.length})',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Theme.of(context).primaryColor),
                        ).animate().fadeIn(duration: 400.ms);
                      },
                    ),
                    Row(
                      children: [
                        TextButton.icon(
                          icon: _isSyncing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.refresh_rounded, size: 20),
                          label: Text(_isSyncing ? 'Sincronizando...' : 'Actualizar'),
                          onPressed: _isSyncing
                              ? null
                              : _sincronizarConSupabase,
                        ).animate().fadeIn(duration: 500.ms),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                
                // --- SOLUCIÓN MEJORADA: SCROLL VERTICAL Y HORIZONTAL CON ESPACIADOR FUNCIONAL ---
                Container(
                  height: 500, // Altura fija para la tabla con scroll
                  child: Scrollbar(
                    controller: _verticalScrollController,
                    thumbVisibility: true,
                    trackVisibility: true,
                    thickness: 8.0,
                    radius: const Radius.circular(4.0),
                    child: SingleChildScrollView(
                      controller: _verticalScrollController,
                      scrollDirection: Axis.vertical,
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          Scrollbar(
                            controller: _horizontalScrollController,
                            thumbVisibility: true,
                            thickness: 8.0,
                            radius: const Radius.circular(4.0),
                            child: SingleChildScrollView(
                              controller: _horizontalScrollController,
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              child: DataTableTheme(
                                data: DataTableThemeData(
                                  headingRowColor: WidgetStateProperty.all(const Color(0xFF1a4e8a)),
                                  headingTextStyle: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    letterSpacing: 1.1,
                                  ),
                                ),
                                child: DataTable(
                                  showCheckboxColumn: true,
                                  sortAscending: true,
                                  sortColumnIndex: 1,
                                  columns: const <DataColumn>[
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.numbers,
                                        text: 'Nº CASO',
                                        tooltip: 'Número de identificación del caso',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.person_outline,
                                        text: 'NOMBRE FUNCIONARIO',
                                        tooltip: 'Nombre completo del funcionario involucrado',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.fingerprint,
                                        text: 'Nº CÉDULA',
                                        tooltip: 'Número de Cédula del funcionario',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.badge_outlined,
                                        text: 'CARGO FUNCIONARIO',
                                        tooltip: 'Cargo que ocupa el funcionario',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.business_center_outlined,
                                        text: 'UNIDAD ORGANIZACIONAL',
                                        tooltip: 'Unidad organizacional del funcionario',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.location_on_outlined,
                                        text: 'PROVINCIA',
                                        tooltip: 'Ubicación geográfica del caso',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.warning_amber_outlined,
                                        text: 'TIPO DE FALTA',
                                        tooltip: 'Gravedad de la falta cometida',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.gavel_rounded,
                                        text: 'SANCIÓN APLICADA',
                                        tooltip: 'Medida disciplinaria aplicada',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.explore_outlined,
                                        text: 'DIRECCIÓN OPERATIVA',
                                        tooltip: 'Dirección operativa responsable',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.hourglass_empty_outlined,
                                        text: 'ESTADO ACTUAL',
                                        tooltip: 'Estado actual del caso',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.calendar_today_outlined,
                                        text: 'FECHA REGISTRO',
                                        tooltip: 'Fecha de registro del caso',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.play_arrow_outlined,
                                        text: 'FECHA DE INICIO',
                                        tooltip: 'Fecha de inicio de la investigación',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.stop_outlined,
                                        text: 'FECHA DE CIERRE',
                                        tooltip: 'Fecha de cierre del caso',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.person_search,
                                        text: 'INVESTIGADOR ASIGNADO',
                                        tooltip: 'Investigador asignado al caso',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.timer,
                                        text: 'TIEMPO ASIGNADO (DÍAS)',
                                        tooltip: 'Tiempo asignado para la investigación en días',
                                      ),
                                    ),
                                    DataColumn(
                                      label: _EnhancedTableHeader(
                                        icon: Icons.more_vert_outlined,
                                        text: 'ACCIONES',
                                        tooltip: 'Operaciones disponibles para el caso',
                                      ),
                                    ),
                                  ],
                                  rows: _filteredCasos.asMap().entries.map((entry) {
                                    final index = entry.key;
                                    final caso = entry.value;
                                    return DataRow(
                                      color: WidgetStateProperty.all(index % 2 == 0 ? Colors.white : Colors.grey[50]),
                                      onSelectChanged: (selected) {
                                        if (selected == true) {
                                          _mostrarModalEdicion(caso);
                                        }
                                      },
                                      cells: <DataCell>[
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF0A2342).withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              caso.numeroCaso,
                                              style: const TextStyle(
                                                color: Color(0xFF0A2342),
                                                fontWeight: FontWeight.w600,
                                                fontSize: 11.5,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            child: Text(
                                              caso.nombreFuncionario,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            child: Text(
                                              caso.numeroCedula ?? '',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontFamily: 'monospace',
                                                color: Colors.blueGrey[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            child: Text(
                                              caso.cargoFuncionario,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            child: Text(
                                              caso.unidad,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: Colors.black87,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.grey[100],
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: Colors.grey[300]!),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.location_on, size: 12, color: Colors.grey[600]),
                                                const SizedBox(width: 4),
                                                Text(caso.provincia, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                                              ],
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: _getGravedadColor(caso.tipoFalta),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: _getGravedadIcon(caso.tipoFalta),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: _getSancionColor(caso.sancion),
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(
                                                color: _getSancionBorderColor(caso.sancion),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.gavel,
                                                  size: 12,
                                                  color: _getSancionTextColor(caso.sancion),
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  caso.sancion,
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w500,
                                                    color: _getSancionTextColor(caso.sancion),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.blue[50],
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: Colors.blue[100]!),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.explore, size: 12, color: Colors.blue[600]),
                                                const SizedBox(width: 4),
                                                Text(caso.direccionOperativa, style: TextStyle(fontSize: 11, color: Colors.blue[800])),
                                              ],
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: _getBadgeColor(caso.estado),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              caso.estado,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.grey[50],
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.calendar_today, size: 12, color: Colors.grey[600]),
                                                const SizedBox(width: 4),
                                                Text(caso.fechaRegistroFormatted, style: TextStyle(fontSize: 11, color: Colors.grey[700])), // CORREGIDO
                                              ],
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            child: Text(
                                              caso.fechaInicioFormatted,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            child: Text(
                                              caso.fechaCierreFormatted,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            child: Text(
                                              caso.investigadorAsignado ?? '',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            child: Text(
                                              caso.diasTranscurridos?.toString() ?? '',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                        // NUEVO: CELDA DE ACCIONES REFACTORIZADA CON CONSUMER
                                        DataCell(
                                          Consumer<CasosService>(
                                            builder: (context, casosService, child) {
                                              return Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    IconButton(
                                                      icon: const Icon(Icons.visibility_outlined, color: Colors.blueGrey, size: 18),
                                                      tooltip: 'Ver Detalles del Caso',
                                                      onPressed: () => _mostrarModalDetalles(context, caso),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(Icons.edit_outlined, color: Colors.blue, size: 18),
                                                      tooltip: 'Editar Caso',
                                                      onPressed: () => _mostrarModalEdicion(caso),
                                                    ),
                                                    // BOTÓN DE ELIMINACIÓN REFACTORIZADO
                                                    IconButton(
                                                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                                      tooltip: 'Eliminar Caso',
                                                      onPressed: () => _mostrarConfirmacionEliminacion(context, caso),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                      ],
                                    );
                                  }).toList(),
                                ),
                              ),
                            ),
                          ),
                          Container(
                            height: 50,
                            width: double.infinity,
                            color: Colors.transparent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),
                // NUEVO: Barra espaciadora adicional para facilitar navegación
                Container(
                  height: 50, // Espacio adicional al final de la tabla
                  width: double.infinity,
                  color: Colors.transparent,
                )
              ],
            ),
          ).animate().fadeIn(duration: 900.ms)
        ],
      ),
    );
  }

  // --- WIDGET PARA MÉTRICAS INTERACTIVAS ---
  Widget _buildInteractiveMetricCard({
    required IconData iconData,
    required Color iconColor,
    required String value,
    required String label,
    required String trendPercentage,
    required bool isPositiveTrend,
    required Color backgroundColor,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final trendColor = isPositiveTrend ? Colors.green[700] : Colors.red[700];

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.0),
      child: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12.0),
          border: isActive ? Border.all(color: theme.colorScheme.secondary, width: 2) : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8.0),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Icon(iconData, color: iconColor, size: 24.0),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                  decoration: BoxDecoration(
                    color: trendColor?.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        !isPositiveTrend ? Icons.trending_down : Icons.trending_up,
                        color: trendColor,
                        size: 14.0,
                      ),
                      const SizedBox(width: 4.0),
                      Text(
                        trendPercentage,
                        style: TextStyle(
                          color: trendColor,
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16.0),
            Text(
              value,
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: 28.0,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.labelSmall?.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// NUEVO WIDGET: Encabezado de tabla mejorado con íconos y tooltips
class _EnhancedTableHeader extends StatelessWidget {
  final IconData icon;
  final String text;
  final String tooltip;

  const _EnhancedTableHeader({
    required this.icon, 
    required this.text,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon, 
              size: 16, 
              color: Colors.white,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text.toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  letterSpacing: 1.0,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 300.ms);
  }
}
