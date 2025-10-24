import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlong;
import 'package:provider/provider.dart';
import 'models.dart';
import 'services/casos_service.dart';

class MapScreen extends StatelessWidget {
  final List<ProvinciaSummary> summaries;
  final String
      selectedMetric; // Opciones: totalCasos, tasaCriticalidad, duracionPromedio

  const MapScreen({
    super.key,
    required this.summaries,
    required this.selectedMetric,
  });

  Color _getColorForMetric(String provincia, CasosService service) {
    final metrics = service.provinciaMetrics;
    if (!metrics.containsKey(provincia)) {
      return Colors.grey.withOpacity(0.5);
    }

    final provinciaMetric = metrics[provincia]!;
    double value;
    double maxVal = 0;
    double minVal = double.infinity;

    switch (selectedMetric) {
      case 'tasaCriticalidad':
        metrics.values.forEach((m) {
          if (m.tasaCriticalidad > maxVal) maxVal = m.tasaCriticalidad;
          if (m.tasaCriticalidad < minVal) minVal = m.tasaCriticalidad;
        });
        value = provinciaMetric.tasaCriticalidad;
        break;
      case 'duracionPromedio':
        metrics.values.forEach((m) {
          if (m.duracionPromedio > maxVal) maxVal = m.duracionPromedio;
          if (m.duracionPromedio < minVal) minVal = m.duracionPromedio;
        });
        value = provinciaMetric.duracionPromedio;
        break;
      default: // totalCasos
        metrics.values.forEach((m) {
          if (m.totalCasos > maxVal) maxVal = m.totalCasos.toDouble();
          if (m.totalCasos < minVal) minVal = m.totalCasos.toDouble();
        });
        value = provinciaMetric.totalCasos.toDouble();
        break;
    }

    if (maxVal == minVal || value == 0) {
      return Colors.green.withOpacity(0.6);
    }

    final double normalizedValue = (value - minVal) / (maxVal - minVal);

    if (normalizedValue <= 0.5) {
      return Color.lerp(Colors.green, Colors.yellow, normalizedValue * 2)!;
    } else {
      return Color.lerp(
          Colors.yellow, Colors.red, (normalizedValue - 0.5) * 2)!;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      options: MapOptions(
        initialCenter: latlong.LatLng(18.7357, -70.1627),
        initialZoom: 7.5,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
        ),
        MarkerLayer(
          markers: _buildMarkers(context),
        ),
      ],
    );
  }

  List<Marker> _buildMarkers(BuildContext context) {
    final casosService = Provider.of<CasosService>(context, listen: false);
    return summaries
        .map((summary) {
          final coordinates = _provinceCoordinates[summary.provincia];
          if (coordinates == null) return null;

          final color = _getColorForMetric(summary.provincia, casosService);

          return Marker(
            width: 80.0,
            height: 80.0,
            point: coordinates,
            child: GestureDetector(
              onTap: () => casosService.seleccionarProvinciaMapa(
                  summary.provincia, summary.caseCount),
              child: _AnimatedCircleMarker(
                size: summary.caseCount.toDouble(),
                color: color,
                provincia: summary.provincia,
                caseCount: summary.caseCount,
              ),
            ),
          );
        })
        .whereType<Marker>()
        .toList();
  }
}

class _AnimatedCircleMarker extends StatefulWidget {
  final double size;
  final Color color;
  final String provincia;
  final int caseCount;

  const _AnimatedCircleMarker({
    required this.size,
    required this.color,
    required this.provincia,
    required this.caseCount,
  });

  @override
  _AnimatedCircleMarkerState createState() => _AnimatedCircleMarkerState();
}

class _AnimatedCircleMarkerState extends State<_AnimatedCircleMarker>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _CirclePainter(
          animation: _controller,
          size: widget.size,
          color: widget.color,
          provincia: widget.provincia,
          caseCount: widget.caseCount,
        ),
        size: Size.infinite,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _CirclePainter extends CustomPainter {
  final Animation<double> animation;
  final double size;
  final Color color;
  final String provincia;
  final int caseCount;

  _CirclePainter({
    required this.animation,
    required this.size,
    required this.color,
    required this.provincia,
    required this.caseCount,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = (this.size * 2).clamp(10.0, 40.0);

    final waveColor = color.withAlpha((128 * (1 - animation.value)).toInt());
    canvas.drawCircle(
        center, baseRadius + animation.value * 10, Paint()..color = waveColor);

    canvas.drawCircle(
        center, baseRadius, Paint()..color = color.withAlpha(180));

    final textPainter = TextPainter(
      textAlign: TextAlign.center,
      text: TextSpan(
        text: '$provincia\n$caseCount',
        style: const TextStyle(
          color: Colors.black,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(color: Colors.white, blurRadius: 2),
            Shadow(color: Colors.white, blurRadius: 4)
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_CirclePainter oldDelegate) {
    return oldDelegate.size != size ||
        oldDelegate.color != color ||
        oldDelegate.provincia != provincia ||
        oldDelegate.caseCount != caseCount ||
        oldDelegate.animation != animation;
  }
}

const _provinceCoordinates = {
  'Azua': latlong.LatLng(18.65, -70.73),
  'Bahoruco': latlong.LatLng(18.5, -71.4),
  'Barahona': latlong.LatLng(18.21, -71.1),
  'Dajabón': latlong.LatLng(19.55, -71.71),
  'Distrito Nacional': latlong.LatLng(18.47, -69.95),
  'Duarte': latlong.LatLng(19.22, -70.13),
  'El Seibo': latlong.LatLng(18.76, -69.04),
  'Elías Piña': latlong.LatLng(18.88, -71.68),
  'Espaillat': latlong.LatLng(19.5, -70.42),
  'Hato Mayor': latlong.LatLng(18.76, -69.26),
  'Hermanas Mirabal': latlong.LatLng(19.39, -70.35),
  'Independencia': latlong.LatLng(18.3, -71.7),
  'La Altagracia': latlong.LatLng(18.6, -68.6),
  'La Romana': latlong.LatLng(18.43, -68.97),
  'La Vega': latlong.LatLng(19.22, -70.53),
  'María Trinidad Sánchez': latlong.LatLng(19.4, -69.9),
  'Monseñor Nouel': latlong.LatLng(18.92, -70.38),
  'Monte Cristi': latlong.LatLng(19.85, -71.65),
  'Monte Plata': latlong.LatLng(18.8, -69.78),
  'Pedernales': latlong.LatLng(17.9, -71.74),
  'Peravia': latlong.LatLng(18.3, -70.33),
  'Puerto Plata': latlong.LatLng(19.78, -70.69),
  'Samaná': latlong.LatLng(19.2, -69.33),
  'San Cristóbal': latlong.LatLng(18.42, -70.1),
  'San José de Ocoa': latlong.LatLng(18.55, -70.5),
  'San Juan': latlong.LatLng(18.8, -71.23),
  'San Pedro de Macorís': latlong.LatLng(18.46, -69.3),
  'Sánchez Ramírez': latlong.LatLng(19.07, -70.15),
  'Santiago': latlong.LatLng(19.45, -70.7),
  'Santo Domingo': latlong.LatLng(18.5, -69.9),
  'Santiago Rodríguez': latlong.LatLng(19.47, -71.34),
  'Valverde': latlong.LatLng(19.62, -71.03),
};
