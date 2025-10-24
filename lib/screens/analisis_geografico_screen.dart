//import 'package:casetrack/components/province_filter_dropdown.dart';
import 'package:casetrack/screens/full_screen_map_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import 'package:casetrack/services/casos_service.dart';
import '../map_screen.dart'; // Import the new map screen

// --- PANTALLA DE ANÁLISIS GEOGRÁFICO (CON GRÁFICO CIRCULAR) ---

class AnalisisGeograficoScreen extends StatefulWidget {
  const AnalisisGeograficoScreen({super.key});

  @override
  State<AnalisisGeograficoScreen> createState() =>
      _AnalisisGeograficoScreenState();
}

class _AnalisisGeograficoScreenState extends State<AnalisisGeograficoScreen>
    with AutomaticKeepAliveClientMixin {
  String _selectedMetric =
      'totalCasos'; // Opciones: totalCasos, tasaCriticalidad, duracionPromedio

  @override
  bool get wantKeepAlive => true;

  // LISTA COMPLETA DE LAS 38 PROVINCIAS
  final List<String> _todasLasProvincias = [
    'Todas',
    'Azua',
    'Bahoruco',
    'Barahona',
    'Dajabón',
    'Distrito Nacional',
    'Duarte',
    'El Seibo',
    'Elías Piña',
    'Espaillat',
    'Hato Mayor',
    'Hermanas Mirabal',
    'Independencia',
    'La Altagracia',
    'La Romana',
    'La Vega',
    'María Trinidad Sánchez',
    'Monseñor Nouel',
    'Monte Cristi',
    'Monte Plata',
    'Pedernales',
    'Peravia',
    'Puerto Plata',
    'Samaná',
    'San Cristóbal',
    'San José de Ocoa',
    'San Juan',
    'San Pedro de Macorís',
    'Sánchez Ramírez',
    'Santiago',
    'Santo Domingo',
    'Santiago Rodríguez',
    'Valverde',
    'Boca Chica',
    'Punta Cana',
    'Jarabacoa',
    'Constanza',
    'Las Terrenas',
    'Cabarete'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final casosService = Provider.of<CasosService>(context, listen: false);
      casosService.inicializarFiltros();
      casosService.fetchProvinceSummaries(); // Fetch summaries
    });
  }

  Widget _buildProvinciaInfoPanel() {
    return Consumer<CasosService>(
      builder: (context, casosService, child) {
        if (casosService.selectedProvinciaMapa == null) {
          return const SizedBox
              .shrink(); // No ocupa espacio si no hay nada seleccionado
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
              border: Border.all(
                color: const Color(0xFF0A2342),
                width: 2,
              ),
            ),
            child: Row(
              children: [
                // Icono
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A2342).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.assignment_outlined,
                    color: Color(0xFF0A2342),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                // Información
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        casosService.selectedProvinciaMapa!,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0A2342),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${casosService.casosProvinciaSeleccionada} casos disciplinarios registrados',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                // Botón cerrar
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.grey),
                  onPressed: () {
                    casosService.deseleccionarProvinciaMapa();
                  },
                ),
              ],
            ),
          ).animate().fadeIn().slideY(begin: -0.2),
        );
      },
    );
  }

  // --- NUEVO: MÉTODO PARA MOSTRAR MODAL DE PROVINCIA SIN DATOS ---
  void _mostrarModalProvinciaSinDatos(BuildContext context, String provincia) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.orange[800]),
              const SizedBox(width: 8),
              const Text('Información'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'La provincia "$provincia" no tiene casos disciplinarios registrados.',
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 8),
              const Text(
                'Puede seleccionar otra provincia o "Todas" para ver todos los casos disponibles.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                final casosService =
                    Provider.of<CasosService>(context, listen: false);
                casosService.ocultarAlertaProvinciaSinDatos();
              },
              child: const Text('Entendido'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                final casosService =
                    Provider.of<CasosService>(context, listen: false);
                casosService.clearFiltroBarChart();
              },
              child: const Text('Ver Todas'),
            ),
          ],
        );
      },
    );
  }

  // --- NUEVO: WIDGET PARA MOSTRAR ALERTA DE PROVINCIA SIN DATOS ---
  Widget _buildAlertaProvinciaSinDatos() {
    return Consumer<CasosService>(
      builder: (context, casosService, child) {
        if (!casosService.mostrarAlertaProvinciaSinDatos ||
            casosService.provinciaSinDatos == null) {
          return const SizedBox();
        }

        // Usar WidgetsBinding para mostrar el modal después de que se construya el árbol
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (casosService.mostrarAlertaProvinciaSinDatos) {
            _mostrarModalProvinciaSinDatos(
                context, casosService.provinciaSinDatos!);
          }
        });

        return const SizedBox();
      },
    );
  }

  // NUEVO: Método para construir el gráfico de barras mejorado
  Widget _buildBarChartMejorado() {
    return Consumer<CasosService>(
      builder: (context, casosService, child) {
        final datos = casosService.getDatosGraficoBarras();
        final List<String> provincias = datos['provincias'];
        final List<BarChartGroupData> barGroups = datos['barGroups'];
        final int totalCasos = datos['totalCasos'];
        final double maxY = datos['maxY'];

        // --- MODIFICACIÓN: SIEMPRE MOSTRAR EL GRÁFICO, INCLUSO SIN DATOS ---
        return Container(
          height: 500,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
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
              // Header del gráfico
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Distribución de Casos por Provincia',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0A2342),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Color(0xFF0A2342).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Total: $totalCasos casos',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0A2342),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Visualización clara y profesional de casos disciplinarios por ubicación geográfica',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),

              // Filtro autónomo para el gráfico de barras
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.filter_list, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Text(
                      'Filtrar por provincia:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: casosService.provinciaBarChart,
                        items: _todasLasProvincias.map((provincia) {
                          return DropdownMenuItem(
                            value: provincia,
                            child: Text(provincia),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          casosService.setProvinciaBarChart(newValue);
                        },
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (casosService.provinciaBarChart != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () {
                          casosService.clearFiltroBarChart();
                        },
                        tooltip: 'Limpiar filtro',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // --- MODIFICACIÓN: CONTENIDO CONDICIONAL DEL GRÁFICO ---
              if (provincias.isEmpty)
                // Estado cuando no hay datos
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bar_chart_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          casosService.provinciaBarChart != null &&
                                  casosService.provinciaBarChart != 'Todas'
                              ? 'No hay casos registrados para la provincia seleccionada'
                              : 'No hay datos disponibles para mostrar',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Intente seleccionar otra provincia o "Todas" para ver todos los casos',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        if (casosService.provinciaBarChart != null &&
                            casosService.provinciaBarChart != 'Todas')
                          ElevatedButton(
                            onPressed: () {
                              casosService.clearFiltroBarChart();
                            },
                            child: const Text('Ver Todas las Provincias'),
                          ),
                      ],
                    ),
                  ),
                )
              else
                // Estado cuando hay datos - Gráfico normal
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
                            final provincia = provincias[groupIndex];
                            final cantidad = rod.toY.toInt();
                            return BarTooltipItem(
                              '$provincia\n$cantidad caso${cantidad != 1 ? 's' : ''}',
                              TextStyle(
                                color: Color(0xFF0A2342),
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

                              if (index >= 0 && index < provincias.length) {
                                return SideTitleWidget(
                                  meta: meta,
                                  space: 4,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      provincias[index],
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey[700],
                                        fontWeight: FontWeight.w500,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                );
                              }

                              return const Text('');
                            },
                            reservedSize: 42,
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (double value, TitleMeta meta) {
                              if (value == meta.max) {
                                return const Text('');
                              }
                              return Text(
                                value.toInt().toString(),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        // CORRECCIÓN: Asegurar que el intervalo no sea cero
                        horizontalInterval:
                            maxY > 0 ? (maxY > 10 ? (maxY / 5) : 1) : 1,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: Colors.grey[100],
                            strokeWidth: 1,
                          );
                        },
                      ),
                      barGroups: barGroups,
                      maxY: maxY,
                      minY: 0,
                    ),
                  ).animate(
                    effects: [
                      SlideEffect(
                        begin: Offset(0, 0.5),
                        end: Offset.zero,
                        duration: 1500.ms,
                        curve: Curves.easeOutCubic,
                      ),
                      FadeEffect(
                        duration: 1200.ms,
                        curve: Curves.easeInOut,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // Leyenda informativa
              if (provincias.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cada barra representa el total de casos disciplinarios en una provincia. Pase el cursor sobre las barras para ver detalles.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // NUEVO: Método para construir el gráfico circular simplificado
  Widget _buildPieChart() {
    return Consumer<CasosService>(
      builder: (context, casosService, child) {
        final datos = casosService.getDatosGraficoCircular();
        final bool tieneDatos = datos['tieneDatos'] ?? false;
        final int totalCasos = datos['totalCasos'] ?? 0;

        // CORRECCIÓN: Asegurar que sections sea explícitamente List<PieChartSectionData>
        final List<PieChartSectionData> sections =
            (datos['sections'] as List<dynamic>?)
                    ?.cast<PieChartSectionData>() ??
                [];

        final Map<String, int> casosPorTipoFalta =
            datos['casosPorTipoFalta'] ?? {};

        return Container(
          height: 500,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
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
              // Header del gráfico
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Evolución de Casos por Tipo de Falta',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0A2342),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Color(0xFF0A2342).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Total: $totalCasos casos',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0A2342),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Distribución porcentual de casos disciplinarios por gravedad',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),

              // Filtro simplificado de provincia
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Text(
                      'Filtrar por provincia:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue:
                            casosService.selectedProvinciaGraficoCircular,
                        items: _todasLasProvincias.map((provincia) {
                          return DropdownMenuItem(
                            value: provincia,
                            child: Text(provincia),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          casosService
                              .setSelectedProvinciaGraficoCircular(newValue);
                        },
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Contenido del gráfico
              if (!tieneDatos)
                // Estado cuando no hay datos
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.pie_chart_outline,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No hay datos disponibles para mostrar',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Intente ajustar los filtros para ver los casos disponibles.',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              else
                // Estado cuando hay datos - Gráfico circular
                Expanded(
                  child: Row(
                    children: [
                      // Gráfico circular
                      Expanded(
                        flex: 2,
                        child: PieChart(
                          PieChartData(
                            sections: sections,
                            centerSpaceRadius: 40,
                            sectionsSpace: 4,
                            startDegreeOffset: -90,
                          ),
                        ).animate(
                          effects: [
                            SlideEffect(
                              begin: Offset(0, 0.5),
                              end: Offset.zero,
                              duration: 1500.ms,
                              curve: Curves.easeOutCubic,
                            ),
                            FadeEffect(
                              duration: 1200.ms,
                              curve: Curves.easeInOut,
                            ),
                          ],
                        ),
                      ),
                      // Leyenda
                      Expanded(
                        flex: 1,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLeyendaItem('Muy Grave', Colors.red,
                                casosPorTipoFalta['Muy Grave'] ?? 0),
                            const SizedBox(height: 12),
                            _buildLeyendaItem('Grave', Colors.orange,
                                casosPorTipoFalta['Grave'] ?? 0),
                            const SizedBox(height: 12),
                            _buildLeyendaItem('Leve', Colors.green,
                                casosPorTipoFalta['Leve'] ?? 0),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // Información adicional
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        casosService.selectedProvinciaGraficoCircular == 'Todas'
                            ? 'Mostrando la distribución de todos los casos disciplinarios por tipo de falta.'
                            : 'Mostrando la distribución de casos para ${casosService.selectedProvinciaGraficoCircular} por tipo de falta.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // NUEVO: Método para construir items de leyenda
  Widget _buildLeyendaItem(String label, Color color, int cantidad) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey[700],
            ),
          ),
        ),
        Text(
          '$cantidad',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  // NUEVO: Método para construir el gráfico de barras por Dirección Operativa
  Widget _buildBarChartDireccionesOperativas() {
    return Consumer<CasosService>(
      builder: (context, casosService, child) {
        final datos = casosService.getDatosGraficoBarrasDireccionesOperativas();
        final List<String> direcciones = datos['direcciones'];
        final List<BarChartGroupData> barGroups = datos['barGroups'];
        final int totalCasos = datos['totalCasos'];
        final double maxY = datos['maxY'];

        return Container(
          height: 500,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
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
              // Header del gráfico
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Distribución de Casos por Dirección Operativa',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0A2342),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Color(0xFF0A2342).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Total: $totalCasos casos',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0A2342),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Visualización clara y profesional de casos disciplinarios por dirección operativa',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16),

              // Filtro autónomo para el gráfico de barras (mismo que el gráfico de provincias)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.filter_list, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Text(
                      'Filtrar por provincia:',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: casosService.provinciaBarChart,
                        items: _todasLasProvincias.map((provincia) {
                          return DropdownMenuItem(
                            value: provincia,
                            child: Text(provincia),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          casosService.setProvinciaBarChart(newValue);
                        },
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding:
                              EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (casosService.provinciaBarChart != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () {
                          casosService.clearFiltroBarChart();
                        },
                        tooltip: 'Limpiar filtro',
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Contenido del gráfico
              if (direcciones.isEmpty)
                // Estado cuando no hay datos
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bar_chart_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          casosService.provinciaBarChart != null &&
                                  casosService.provinciaBarChart != 'Todas'
                              ? 'No hay casos registrados para la provincia seleccionada'
                              : 'No hay datos disponibles para mostrar',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Intente seleccionar otra provincia o "Todas" para ver todos los casos',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        if (casosService.provinciaBarChart != null &&
                            casosService.provinciaBarChart != 'Todas')
                          ElevatedButton(
                            onPressed: () {
                              casosService.clearFiltroBarChart();
                            },
                            child: const Text('Ver Todas las Provincias'),
                          ),
                      ],
                    ),
                  ),
                )
              else
                // Estado cuando hay datos - Gráfico normal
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
                            final direccion = direcciones[groupIndex];
                            final cantidad = rod.toY.toInt();
                            return BarTooltipItem(
                              '$direccion\n$cantidad caso${cantidad != 1 ? 's' : ''}',
                              TextStyle(
                                color: Color(0xFF0A2342),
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

                              if (index >= 0 && index < direcciones.length) {
                                return SideTitleWidget(
                                  meta: meta,
                                  space: 4,
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      direcciones[index],
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey[700],
                                        fontWeight: FontWeight.w500,
                                      ),
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                );
                              }

                              return const Text('');
                            },
                            reservedSize: 42,
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (double value, TitleMeta meta) {
                              if (value == meta.max) {
                                return const Text('');
                              }
                              return Text(
                                value.toInt().toString(),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w500,
                                ),
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: Border.all(
                          color: Colors.grey[300]!,
                          width: 1,
                        ),
                      ),
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        // CORRECCIÓN: Asegurar que el intervalo no sea cero
                        horizontalInterval:
                            maxY > 0 ? (maxY > 10 ? (maxY / 5) : 1) : 1,
                        getDrawingHorizontalLine: (value) {
                          return FlLine(
                            color: Colors.grey[100],
                            strokeWidth: 1,
                          );
                        },
                      ),
                      barGroups: barGroups,
                      maxY: maxY,
                      minY: 0,
                    ),
                  ).animate(
                    effects: [
                      SlideEffect(
                        begin: Offset(0, 0.5),
                        end: Offset.zero,
                        duration: 1500.ms,
                        curve: Curves.easeOutCubic,
                      ),
                      FadeEffect(
                        duration: 1200.ms,
                        curve: Curves.easeInOut,
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),

              // Leyenda informativa
              if (direcciones.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: Colors.grey[600]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Cada barra representa el total de casos disciplinarios en una dirección operativa. Pase el cursor sobre las barras para ver detalles.',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  // Widget temporal para el filtro de provincias
  Widget _buildProvinceFilterDropdown() {
    return Consumer<CasosService>(
      builder: (context, casosService, child) {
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
              Text(
                'Filtro de Provincias',
                style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(height: 12.0),
              Text(
                'Seleccione una provincia para filtrar los casos en el mapa',
                style: TextStyle(
                  fontSize: 12.0,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 16.0),
              DropdownButtonFormField<String>(
                value: casosService.provinciasFiltro.isEmpty
                    ? 'Todas'
                    : casosService.provinciasFiltro.first,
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
                  border: OutlineInputBorder(),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 0, 0, 24.0),
              child: DropdownButtonFormField<String>(
                value: _selectedMetric,
                decoration: const InputDecoration(
                  labelText: 'Métrica del Mapa de Calor',
                  border: OutlineInputBorder(),
                  fillColor: Colors.white,
                  filled: true,
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'totalCasos', child: Text('Total de Casos')),
                  DropdownMenuItem(
                      value: 'tasaCriticalidad',
                      child: Text('Tasa de Criticalidad (%)')),
                  DropdownMenuItem(
                      value: 'duracionPromedio',
                      child: Text('Duración Promedio (Días)')),
                ],
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    setState(() {
                      _selectedMetric = newValue;
                    });
                  }
                },
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Análisis Geográfico',
                        style: theme.textTheme.displayLarge?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontSize: 28,
                        ),
                      ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                      const SizedBox(height: 8.0),
                      Text(
                        'Inteligencia territorial para distribución de casos disciplinarios en República Dominicana.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.textTheme.labelSmall?.color,
                          fontSize: 16,
                        ),
                      ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24.0),
            // SOLUCIÓN: Envolver las tarjetas de métricas en un Consumer para evitar reconstrucciones de toda la pantalla.
            Consumer<CasosService>(
              builder: (context, casosService, child) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    bool useSingleColumn = constraints.maxWidth < 650;
                    return useSingleColumn
                        ? Column(
                            children: [
                              // NUEVA MÉTRICA: Total de Casos
                              _buildMetricCard(
                                iconData: Icons.assignment_outlined,
                                iconColor: Color(0xFF003366),
                                value: casosService.totalCasosGeograficos
                                    .toString(),
                                label: "Total de Casos",
                                trendPercentage:
                                    casosService.tendenciaCasosGeograficos,
                                isPositiveTrend: casosService
                                    .tendenciaCasosGeograficos
                                    .startsWith('+'),
                                backgroundColor: Color(0xFFE3F2FD),
                              )
                                  .animate()
                                  .fadeIn(duration: 400.ms)
                                  .slideY(begin: 20),
                              SizedBox(height: 16),
                              _buildMetricCard(
                                iconData: Icons.work_outline,
                                iconColor: Color(0xFF4527A0),
                                value: casosService.casosActivosGeograficos
                                    .toString(),
                                label: "Casos Activos",
                                trendPercentage:
                                    casosService.tendenciaCasosActivos,
                                isPositiveTrend: casosService
                                    .tendenciaCasosActivos
                                    .startsWith('+'),
                                backgroundColor: Color(0xFFEDE7F6),
                              )
                                  .animate()
                                  .fadeIn(duration: 500.ms)
                                  .slideY(begin: 20),
                              SizedBox(height: 16),
                              _buildMetricCard(
                                iconData: Icons.pause_circle_outline,
                                iconColor: Color(0xFFFF9800),
                                value: casosService.casosSuspendidosGeograficos
                                    .toString(),
                                label: "Casos Suspendidos",
                                trendPercentage:
                                    casosService.tendenciaCasosSuspendidos,
                                isPositiveTrend: casosService
                                    .tendenciaCasosSuspendidos
                                    .startsWith('+'),
                                backgroundColor: Color(0xFFFFF3E0),
                              )
                                  .animate()
                                  .fadeIn(duration: 550.ms)
                                  .slideY(begin: 20),
                              SizedBox(height: 16),
                              _buildMetricCard(
                                iconData: Icons.check_circle_outlined,
                                iconColor: Color(0xFF2E7D32),
                                value: casosService.casosCerradosGeograficos
                                    .toString(),
                                label: "Casos Cerrados",
                                trendPercentage:
                                    casosService.tendenciaCasosCerrados,
                                isPositiveTrend: casosService
                                    .tendenciaCasosCerrados
                                    .startsWith('+'),
                                backgroundColor: Color(0xFFE8F5E9),
                              )
                                  .animate()
                                  .fadeIn(duration: 600.ms)
                                  .slideY(begin: 20),
                              SizedBox(height: 16),
                              _buildMetricCard(
                                iconData: Icons.gavel_rounded,
                                iconColor: Color(0xFF8E24AA),
                                value: casosService
                                    .casosJudicializadosGeograficos
                                    .toString(),
                                label: "Casos Judicializados",
                                trendPercentage:
                                    casosService.tendenciaCasosJudicializados,
                                isPositiveTrend: casosService
                                    .tendenciaCasosJudicializados
                                    .startsWith('+'),
                                backgroundColor: Color(0xFFF3E5F5),
                              )
                                  .animate()
                                  .fadeIn(duration: 650.ms)
                                  .slideY(begin: 20),
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // NUEVA MÉTRICA: Total de Casos
                              Expanded(
                                child: _buildMetricCard(
                                  iconData: Icons.assignment_outlined,
                                  iconColor: Color(0xFF003366),
                                  value: casosService.totalCasosGeograficos
                                      .toString(),
                                  label: "Total de Casos",
                                  trendPercentage:
                                      casosService.tendenciaCasosGeograficos,
                                  isPositiveTrend: casosService
                                      .tendenciaCasosGeograficos
                                      .startsWith('+'),
                                  backgroundColor: Color(0xFFE3F2FD),
                                )
                                    .animate()
                                    .fadeIn(duration: 400.ms)
                                    .slideX(begin: -20),
                              ),
                              SizedBox(width: 16),
                              Expanded(
                                child: _buildMetricCard(
                                  iconData: Icons.work_outline,
                                  iconColor: Color(0xFF4527A0),
                                  value: casosService.casosActivosGeograficos
                                      .toString(),
                                  label: "Casos Activos",
                                  trendPercentage:
                                      casosService.tendenciaCasosActivos,
                                  isPositiveTrend: casosService
                                      .tendenciaCasosActivos
                                      .startsWith('+'),
                                  backgroundColor: Color(0xFFEDE7F6),
                                )
                                    .animate()
                                    .fadeIn(duration: 500.ms)
                                    .slideX(begin: -20),
                              ),
                              SizedBox(width: 16),
                              Expanded(
                                child: _buildMetricCard(
                                  iconData: Icons.pause_circle_outline,
                                  iconColor: Color(0xFFFF9800),
                                  value: casosService
                                      .casosSuspendidosGeograficos
                                      .toString(),
                                  label: "Casos Suspendidos",
                                  trendPercentage:
                                      casosService.tendenciaCasosSuspendidos,
                                  isPositiveTrend: casosService
                                      .tendenciaCasosSuspendidos
                                      .startsWith('+'),
                                  backgroundColor: Color(0xFFFFF3E0),
                                )
                                    .animate()
                                    .fadeIn(duration: 550.ms)
                                    .slideX(begin: -20),
                              ),
                              SizedBox(width: 16),
                              Expanded(
                                child: _buildMetricCard(
                                  iconData: Icons.check_circle_outlined,
                                  iconColor: Color(0xFF2E7D32),
                                  value: casosService.casosCerradosGeograficos
                                      .toString(),
                                  label: "Casos Cerrados",
                                  trendPercentage:
                                      casosService.tendenciaCasosCerrados,
                                  isPositiveTrend: casosService
                                      .tendenciaCasosCerrados
                                      .startsWith('+'),
                                  backgroundColor: Color(0xFFE8F5E9),
                                )
                                    .animate()
                                    .fadeIn(duration: 600.ms)
                                    .slideX(begin: -20),
                              ),
                              SizedBox(width: 16),
                              Expanded(
                                child: _buildMetricCard(
                                  iconData: Icons.gavel_rounded,
                                  iconColor: Color(0xFF8E24AA),
                                  value: casosService
                                      .casosJudicializadosGeograficos
                                      .toString(),
                                  label: "Casos Judicializados",
                                  trendPercentage:
                                      casosService.tendenciaCasosJudicializados,
                                  isPositiveTrend: casosService
                                      .tendenciaCasosJudicializados
                                      .startsWith('+'),
                                  backgroundColor: Color(0xFFF3E5F5),
                                )
                                    .animate()
                                    .fadeIn(duration: 650.ms)
                                    .slideX(begin: -20),
                              ),
                            ],
                          );
                  },
                );
              },
            ),
            const SizedBox(height: 24.0),

            // Panel de información de provincia seleccionada (movido aquí)
            _buildProvinciaInfoPanel(),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: SizedBox(
                    height: 600,
                    child: Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12.0),
                            border: Border.all(color: Colors.grey[300]!),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.0),
                            child: Consumer<CasosService>(
                              builder: (context, casosService, child) {
                                return MapScreen(
                                    summaries:
                                        casosService.filteredProvinceSummaries,
                                    selectedMetric: _selectedMetric);
                              },
                            ),
                          ),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: IconButton(
                            icon: const Icon(Icons.fullscreen,
                                color: Colors.black),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (newContext) =>
                                      ChangeNotifierProvider.value(
                                    value: Provider.of<CasosService>(context,
                                        listen: false),
                                    child: FullScreenMapScreen(
                                        selectedMetric: _selectedMetric),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 1,
                  child: _buildProvinceFilterDropdown(),
                ),
              ],
            ),
            const SizedBox(height: 24.0),

            // --- NUEVO: AGREGAR ALERTA DE PROVINCIA SIN DATOS ---
            _buildAlertaProvinciaSinDatos(),

            // NUEVO: GRÁFICO DE BARRAS MEJORADO AUTÓNOMO
            _buildBarChartMejorado()
                .animate()
                .fadeIn(duration: 900.ms)
                .slideY(begin: 20),
            const SizedBox(height: 24.0),

            // NUEVO: GRÁFICO CIRCULAR SIMPLIFICADO
            _buildPieChart()
                .animate()
                .fadeIn(duration: 1000.ms)
                .slideY(begin: 20),
            const SizedBox(height: 24.0),

            // NUEVO: GRÁFICO DE BARRAS POR DIRECCIÓN OPERATIVA
            _buildBarChartDireccionesOperativas()
                .animate()
                .fadeIn(duration: 1100.ms)
                .slideY(begin: 20),
            const SizedBox(height: 24.0),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData iconData,
    required Color iconColor,
    required String value,
    required String label,
    required String trendPercentage,
    required bool isPositiveTrend,
    required Color backgroundColor,
  }) {
    final theme = Theme.of(context);
    final trendColor = isPositiveTrend ? Colors.green[700] : Colors.red[700];

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12.0),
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
                child: Icon(
                  iconData,
                  color: iconColor,
                  size: 24.0,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                decoration: BoxDecoration(
                  color: trendColor?.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Row(
                  children: [
                    Icon(
                      isPositiveTrend ? Icons.trending_up : Icons.trending_down,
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
    );
  }
}
