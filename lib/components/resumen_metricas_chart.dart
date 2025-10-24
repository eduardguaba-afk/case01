import 'package:casetrack/services/casos_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class ResumenMetricasChart extends StatelessWidget {
  const ResumenMetricasChart({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<CasosService>(
      builder: (context, casosService, child) {
        final chartData = casosService.getDatosGraficoColumnasAgrupadas();

        // Si no hay datos, mostrar un mensaje o un widget vacío
        if (chartData.isEmpty) {
          return const Center(
            child: Text(
              'No hay datos suficientes para mostrar la evolución de métricas.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          );
        }

        return SfCartesianChart(
          title: const ChartTitle(
            text: 'Métricas Disciplinarias por Mes',
            textStyle: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0A2342), // Azul oscuro institucional
            ),
          ),
          primaryXAxis: const CategoryAxis(
            majorGridLines: MajorGridLines(width: 0),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.black54,
            ),
          ),
          primaryYAxis: const NumericAxis(
            minimum: 0,
            labelFormat: '{value}',
            majorTickLines: MajorTickLines(size: 0),
            axisLine: AxisLine(width: 0),
            labelStyle: TextStyle(
              color: Colors.black54,
            ),
          ),
          legend: const Legend(
            isVisible: true,
            position: LegendPosition.bottom,
            overflowMode: LegendItemOverflowMode.wrap,
            textStyle: TextStyle(fontSize: 12),
          ),
          tooltipBehavior: TooltipBehavior(
            enable: true,
            header: '',
            canShowMarker: false,
            format: 'point.x : point.y',
          ),
          // Habilitar el zoom y la panorámica para una mejor exploración
          zoomPanBehavior: ZoomPanBehavior(
            enablePinching: true,
            enablePanning: true,
            zoomMode: ZoomMode.x,
          ),
          series: <CartesianSeries>[
            // No incluimos 'Total de Casos' para no distorsionar la escala
            // y permitir una mejor comparación de las otras métricas.
            _buildColumnSeries(
              dataSource: chartData,
              xValueMapper: (MonthlyCaseMetrics data, _) => data.month,
              yValueMapper: (MonthlyCaseMetrics data, _) => data.activeCases,
              name: 'Activos',
              color: const Color(0xFF2E8B57), // Verde institucional
            ),
            _buildColumnSeries(
              dataSource: chartData,
              xValueMapper: (MonthlyCaseMetrics data, _) => data.month,
              yValueMapper: (MonthlyCaseMetrics data, _) => data.closedCases,
              name: 'Cerrados',
              color: const Color(0xFF708090), // Gris pizarra
            ),
            _buildColumnSeries(
              dataSource: chartData,
              xValueMapper: (MonthlyCaseMetrics data, _) => data.month,
              yValueMapper: (MonthlyCaseMetrics data, _) => data.suspendedCases,
              name: 'Suspendidos',
              color: const Color(0xFFFFA500), // Naranja
            ),
            _buildColumnSeries(
              dataSource: chartData,
              xValueMapper: (MonthlyCaseMetrics data, _) => data.month,
              yValueMapper: (MonthlyCaseMetrics data, _) =>
                  data.judicializedCases,
              name: 'Judicializados',
              color: const Color(0xFFB22222), // Rojo ladrillo
            ),
          ],
        );
      },
    );
  }

  // Método helper para construir las series y evitar repetición de código
  ColumnSeries<MonthlyCaseMetrics, String> _buildColumnSeries({
    required List<MonthlyCaseMetrics> dataSource,
    required String? Function(MonthlyCaseMetrics, int) xValueMapper,
    required num? Function(MonthlyCaseMetrics, int) yValueMapper,
    required String name,
    required Color color,
  }) {
    return ColumnSeries<MonthlyCaseMetrics, String>(
      dataSource: dataSource,
      xValueMapper: xValueMapper,
      yValueMapper: yValueMapper,
      name: name,
      color: color,
      // Ajustes para un diseño más limpio
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(4),
        topRight: Radius.circular(4),
      ),
      // Ancho de las columnas para un mejor espaciado
      width: 0.8,
      spacing: 0.1,
    );
  }
}
