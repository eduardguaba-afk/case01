import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../models.dart';
import '../../services/casos_service.dart';

class ResumenEjecutivoScreen extends StatefulWidget {
  const ResumenEjecutivoScreen({super.key});

  @override
  State<ResumenEjecutivoScreen> createState() =>
      _ResumenEjecutivoScreenAlternativeState();
}

class _ResumenEjecutivoScreenAlternativeState
    extends State<ResumenEjecutivoScreen> with AutomaticKeepAliveClientMixin {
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
            style: TextStyle(
                color: Theme.of(context).colorScheme.error, fontSize: 16),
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
                        style: Theme.of(context)
                            .textTheme
                            .displayLarge
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                              fontSize: 28,
                            ),
                      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                      const SizedBox(height: 8.0),
                      Text(
                        'Vista consolidada y métricas estratégicas para la toma de decisiones.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color:
                                  Theme.of(context).textTheme.labelSmall?.color,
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
                final eficiencia = casosService.totalCasos == 0
                    ? 0
                    : ((casosService.casosCerrados / casosService.totalCasos) *
                        100);
                final tasaCriticalidad = casosService.totalCasos == 0
                    ? 0
                    : ((casosService.casosDisciplinarios
                                .where((caso) =>
                                    caso.estado == 'Judicializado' ||
                                    caso.estado == 'Suspendido')
                                .length /
                            casosService.totalCasos) *
                        100);
                final provinciasConCasos = casosService.casosDisciplinarios
                    .map((c) => c.provincia)
                    .toSet()
                    .length;
                final duracionPromedio =
                    casosService.duracionPromedioCasosCerrados;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth < 750 ? 2 : 4;
                    return GridView.count(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildKPICard(
                          title: 'Eficiencia en Resolución',
                          value: '${eficiencia.toStringAsFixed(1)}%',
                          subtitle: 'Casos cerrados vs total',
                          icon: Icons.trending_up,
                          color: Colors.green,
                        )
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .slideX(begin: -0.2),
                        _buildKPICard(
                          title: 'Tasa de Criticalidad',
                          value: '${tasaCriticalidad.toStringAsFixed(1)}%',
                          subtitle: 'Casos críticos identificados',
                          icon: Icons.warning,
                          color: Colors.orange,
                        )
                            .animate()
                            .fadeIn(duration: 500.ms)
                            .slideX(begin: -0.2),
                        _buildKPICard(
                          title: 'Duración Promedio (Días)',
                          value: duracionPromedio.toStringAsFixed(1),
                          subtitle: 'Tiempo medio de resolución',
                          icon: Icons.hourglass_bottom,
                          color: Colors.purple,
                        )
                            .animate()
                            .fadeIn(duration: 600.ms)
                            .slideX(begin: -0.2),
                        _buildKPICard(
                          title: 'Distribución Geográfica',
                          value: provinciasConCasos.toString(),
                          subtitle: 'Provincias con casos',
                          icon: Icons.map,
                          color: Colors.blue,
                        )
                            .animate()
                            .fadeIn(duration: 700.ms)
                            .slideX(begin: -0.2),
                      ],
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 24.0),

            // Panel de Insights
            _buildInsightsPanel(context)
                .animate()
                .fadeIn(duration: 700.ms)
                .slideY(begin: 20),
            const SizedBox(height: 32.0),
            // Gráfico de Barras de KPIs
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                final datos = casosService.getDatosGraficoKPIs();
                return _buildKpiBarChart(context, datos)
                    .animate()
                    .fadeIn(duration: 700.ms)
                    .slideY(begin: 20);
              },
            ),
            const SizedBox(height: 24.0),

            // Gráfico de Tasa de Resolución
            _buildTasaResolucionChart(context)
                .animate()
                .fadeIn(duration: 750.ms)
                .slideY(begin: 20),
            const SizedBox(height: 24.0),

            // Gráfico de Tendencia del Backlog
            _buildTendenciaBacklogChart(context)
                .animate()
                .fadeIn(duration: 800.ms)
                .slideY(begin: 20),
            const SizedBox(height: 24.0),

            // Resumen de actividades recientes
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                final casosRecientes =
                    casosService.casosDisciplinarios.take(5).toList();
                return _buildActividadesRecientes(context, casosRecientes)
                    .animate()
                    .fadeIn(duration: 800.ms)
                    .slideY(begin: 20);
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
                            child: Text(labels[index],
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w500)),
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
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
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

  Widget _buildActividadesRecientes(
      BuildContext context, List<CasoDisciplinario> casos) {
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

  Widget _buildTasaResolucionChart(BuildContext context) {
    final casosService = Provider.of<CasosService>(context);
    final monthlyData = casosService.getTasaResolucionCreacionMensual;

    if (monthlyData.isEmpty) {
      return const SizedBox.shrink();
    }

    final sortedMonths = monthlyData.keys.toList()..sort();

    final barGroups = <BarChartGroupData>[];
    double maxY = 0;

    for (int i = 0; i < sortedMonths.length; i++) {
      final month = sortedMonths[i];
      final created = monthlyData[month]!['creados']!.toDouble();
      final closed = monthlyData[month]!['cerrados']!.toDouble();

      if (created > maxY) maxY = created;
      if (closed > maxY) maxY = closed;

      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: created,
              color: Colors.blue,
              width: 15,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
            BarChartRodData(
              toY: closed,
              color: Colors.green,
              width: 15,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(4),
                topRight: Radius.circular(4),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 400,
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
            'Creación vs. Resolución Mensual',
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).primaryColor,
            ),
          ),
          const SizedBox(height: 8.0),
          Row(
            children: [
              _buildLegendItem(Colors.blue, 'Casos Creados'),
              const SizedBox(width: 16),
              _buildLegendItem(Colors.green, 'Casos Cerrados'),
            ],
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
                      final month = DateFormat.MMM('es').format(
                          DateFormat('yyyy-MM')
                              .parse(sortedMonths[groupIndex]));
                      final type = rodIndex == 0 ? 'Creados' : 'Cerrados';
                      return BarTooltipItem(
                        '$month\n$type: ${rod.toY.toInt()}',
                        TextStyle(
                          color: rod.color,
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
                        if (index >= 0 && index < sortedMonths.length) {
                          final month = DateFormat.MMM('es').format(
                              DateFormat('yyyy-MM').parse(sortedMonths[index]));
                          return Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(month,
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w500)),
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
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY > 0 ? (maxY / 4).ceilToDouble() : 1,
                ),
                barGroups: barGroups,
                maxY: (maxY * 1.2).ceilToDouble(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget _buildTendenciaBacklogChart(BuildContext context) {
    final casosService = Provider.of<CasosService>(context);
    final spots = casosService.tendenciaBacklog;
    final monthlyData = casosService.getTasaResolucionCreacionMensual;
    final sortedMonths = monthlyData.keys.toList()..sort();

    return Container(
      height: 400,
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
            'Evolución de Casos Activos',
            style: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).primaryColor,
            ),
          ),
          const SizedBox(height: 24.0),
          Expanded(
            child: spots.length < 2
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.show_chart,
                            size: 48, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'Se necesitan más datos históricos para mostrar una tendencia.',
                          textAlign: TextAlign.center,
                          style:
                              TextStyle(fontSize: 16, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  )
                : LineChart(
                    LineChartData(
                      gridData: FlGridData(show: true, drawVerticalLine: false),
                      titlesData: FlTitlesData(
                        show: true,
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (double value, TitleMeta meta) {
                              final index = value.toInt();
                              if (index >= 0 && index < sortedMonths.length) {
                                final month = DateFormat.MMM('es').format(
                                    DateFormat('yyyy-MM')
                                        .parse(sortedMonths[index]));
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(month,
                                      style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500)),
                                );
                              }
                              return const Text('');
                            },
                            reservedSize: 32,
                          ),
                        ),
                        leftTitles: AxisTitles(
                            sideTitles:
                                SideTitles(showTitles: true, reservedSize: 40)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: Colors.redAccent,
                          barWidth: 4,
                          isStrokeCapRound: true,
                          dotData: FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: Colors.redAccent.withOpacity(0.3),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsPanel(BuildContext context) {
    final casosService = Provider.of<CasosService>(context);
    final insights = casosService.insights;

    if (insights.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights, color: Theme.of(context).primaryColor),
              const SizedBox(width: 8.0),
              Text(
                'Puntos de Foco',
                style: TextStyle(
                  fontSize: 18.0,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),
          ...insights
              .map((insight) => Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(insight.substring(0, 1),
                            style: const TextStyle(fontSize: 16)), // Emoji
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            insight.substring(2),
                            style: TextStyle(
                                fontSize: 14, color: Colors.grey[800]),
                          ),
                        ),
                      ],
                    ),
                  ))
              .toList(),
        ],
      ),
    );
  }
}
