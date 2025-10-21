
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' as latlong;

final Map<String, latlong.LatLng> provinceCoordinates = {
    'Azua': latlong.LatLng(18.45319, -70.7349),
    'Bahoruco': latlong.LatLng(18.4863, -71.4150),
    'Barahona': latlong.LatLng(18.20854, -71.10077),
    'Dajabón': latlong.LatLng(19.54878, -71.70829),
    'Distrito Nacional': latlong.LatLng(18.4719, -69.8923),
    'Duarte': latlong.LatLng(19.28939, -70.25787),
    'El Seibo': latlong.LatLng(18.76559, -69.03886),
    'Elías Piña': latlong.LatLng(18.87667, -71.70294),
    'Espaillat': latlong.LatLng(19.62773, -70.27799),
    'Hato Mayor': latlong.LatLng(18.76216, -69.25647),
    'Hermanas Mirabal': latlong.LatLng(19.37350, -70.41883),
    'Independencia': latlong.LatLng(18.48769, -71.85150),
    'La Altagracia': latlong.LatLng(18.61467, -68.71714),
    'La Romana': latlong.LatLng(18.42241, -68.96631),
    'La Vega': latlong.LatLng(19.22378, -70.53276),
    'María Trinidad Sánchez': latlong.LatLng(19.38, -69.85),
    'Monseñor Nouel': latlong.LatLng(18.9418, -70.4113),
    'Monte Cristi': latlong.LatLng(19.8667, -71.6500),
    'Monte Plata': latlong.LatLng(18.81, -69.79),
    'Pedernales': latlong.LatLng(18.0400, -71.7447),
    'Peravia': latlong.LatLng(18.29, -70.33),
    'Puerto Plata': latlong.LatLng(19.7958, -70.6944),
    'Samaná': latlong.LatLng(19.2056, -69.3369),
    'San Cristóbal': latlong.LatLng(18.41667, -70.1),
    'San José de Ocoa': latlong.LatLng(18.55, -70.5),
    'San Juan': latlong.LatLng(18.8059, -71.2299),
    'San Pedro de Macorís': latlong.LatLng(18.46, -69.31),
    'Sánchez Ramírez': latlong.LatLng(19.0000, -70.1667),
    'Santiago': latlong.LatLng(19.4517, -70.6970),
    'Santo Domingo': latlong.LatLng(18.5001, -69.9886),
    'Santiago Rodríguez': latlong.LatLng(19.4167, -71.3333),
    'Valverde': latlong.LatLng(19.5667, -71.0833),
    'Boca Chica': latlong.LatLng(18.45, -69.6),
    'Punta Cana': latlong.LatLng(18.5818, -68.4043),
    'Jarabacoa': latlong.LatLng(19.1168, -70.6359),
    'Constanza': latlong.LatLng(18.91, -70.75),
    'Las Terrenas': latlong.LatLng(19.3110, -69.5428),
    'Cabarete': latlong.LatLng(19.7498, -70.4083),
};

class AnimatedMarker extends StatefulWidget {
  final int count;

  const AnimatedMarker({required this.count, super.key});

  @override
  AnimatedMarkerState createState() => AnimatedMarkerState();
}

class AnimatedMarkerState extends State<AnimatedMarker> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  Widget build(BuildContext context) {
    final double size = 30 + (widget.count * 2.0);
    return FadeTransition(
      opacity: _controller.drive(
        Tween<double>(begin: 0.5, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)),
      ),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.blue.withOpacity(0.7),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            widget.count.toString(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
