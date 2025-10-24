import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../models.dart';
import '../../services/casos_service.dart';

// --- PANTALLA DE CONTROL DE SUSPENDIDOS ---
class ControlSuspendidosScreen extends StatefulWidget {
  const ControlSuspendidosScreen({super.key});

  @override
  State<ControlSuspendidosScreen> createState() =>
      _ControlSuspendidosScreenState();
}

class _ControlSuspendidosScreenState extends State<ControlSuspendidosScreen>
    with AutomaticKeepAliveClientMixin {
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

  Widget _buildCasosList(BuildContext context, List<CasoDisciplinario> casos,
      String titulo, IconData icono) {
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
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
                  Icon(Icons.check_circle_outline,
                      size: 48, color: Colors.green[400]),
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
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8.0, vertical: 4.0),
                        decoration: BoxDecoration(
                          color: caso.estado == 'Suspendido'
                              ? Colors.orange[100]
                              : Colors.red[100],
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: Text(
                          caso.estado == 'Suspendido'
                              ? 'SUSPENDIDO'
                              : 'JUDICIALIZADO',
                          style: TextStyle(
                            color: caso.estado == 'Suspendido'
                                ? Colors.orange[800]
                                : Colors.red[800],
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
                              )
                                  .animate()
                                  .fadeIn(duration: 400.ms)
                                  .slideY(begin: 20),
                              const SizedBox(height: 16),
                              _buildMetricCardEspecial(
                                iconData: Icons.gavel_rounded,
                                iconColor: Color(0xFF8E24AA),
                                value: casosJudicializados.toString(),
                                label: "Casos Judicializados",
                                backgroundColor: Color(0xFFF3E5F5),
                              )
                                  .animate()
                                  .fadeIn(duration: 500.ms)
                                  .slideY(begin: 20),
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
                                )
                                    .animate()
                                    .fadeIn(duration: 400.ms)
                                    .slideX(begin: -20),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildMetricCardEspecial(
                                  iconData: Icons.gavel_rounded,
                                  iconColor: Color(0xFF8E24AA),
                                  value: casosJudicializados.toString(),
                                  label: "Casos Judicializados",
                                  backgroundColor: Color(0xFFF3E5F5),
                                )
                                    .animate()
                                    .fadeIn(duration: 500.ms)
                                    .slideX(begin: -20),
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
            Consumer<CasosService>(builder: (context, casosService, child) {
              final casosJudicializados = casosService.casosDisciplinarios
                  .where((caso) => caso.estado == 'Judicializado')
                  .toList();

              return _buildCasosList(
                context,
                casosJudicializados,
                'Casos Judicializados',
                Icons.gavel_rounded,
              ).animate().fadeIn(duration: 700.ms).slideY(begin: 20);
            }),
          ],
        ),
      ),
    );
  }
}
