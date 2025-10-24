import 'package:casetrack/screens/analisis_geografico_screen.dart';
import 'package:casetrack/screens/auth/login_screen.dart';
import 'package:casetrack/screens/panel_control/panel_de_control_screen.dart';
import 'package:casetrack/screens/resumen/resumen_ejecutivo_screen.dart';
import 'package:casetrack/screens/suspendidos/control_suspendidos_screen.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// --- PANTALLA PRINCIPAL CON BOTTOM NAVIGATION ---
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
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
            padding:
                const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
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
                          )
                              .animate()
                              .fadeIn(duration: 600.ms)
                              .slideX(begin: -0.1),
                          Text(
                            'Junta Revisora de Asuntos Internos',
                            style: TextStyle(
                              color: colorScheme.onPrimary.withAlpha(204),
                              fontSize: 14.0,
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 800.ms)
                              .slideX(begin: -0.1),
                        ],
                      ),
                    ),
                    // Botón de logout - CORREGIDO
                    IconButton(
                      icon: Icon(
                        Icons.logout,
                        color: colorScheme.onPrimary,
                      ),
                      onPressed:
                          _signOut, // CORRECCIÓN: Ahora llama a la función corregida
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
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500))
            ],
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.map_outlined, color: Colors.white),
              SizedBox(height: 4),
              Text('Mapa',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500))
            ],
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.gavel_outlined, color: Colors.white),
              SizedBox(height: 4),
              Text('Suspendidos',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500))
            ],
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.summarize_outlined, color: Colors.white),
              SizedBox(height: 4),
              Text('Resumen',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500))
            ],
          ),
        ],
        onTap: _changeScreen,
      ).animate().fadeIn(duration: 1000.ms),
    );
  }
}
