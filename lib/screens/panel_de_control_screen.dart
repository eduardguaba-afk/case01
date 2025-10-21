import 'package:casetrack/components/resumen_metricas_chart.dart';
import 'package:flutter/material.dart';

class PanelDeControlScreen extends StatefulWidget {
  const PanelDeControlScreen({super.key});

  @override
  State<PanelDeControlScreen> createState() => _PanelDeControlScreenState();
}

class _PanelDeControlScreenState extends State<PanelDeControlScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumen de Métricas Clave'),
      ),
      body: const Padding(
        padding: EdgeInsets.all(16.0),
        child: ResumenMetricasChart(),
      ),
    );
  }
}
