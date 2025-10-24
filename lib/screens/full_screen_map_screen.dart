import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:casetrack/services/casos_service.dart';
import '../map_screen.dart';

class FullScreenMapScreen extends StatelessWidget {
  final String selectedMetric;

  const FullScreenMapScreen({super.key, required this.selectedMetric});

  final List<String> _allProvinces = const [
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
  Widget build(BuildContext context) {
    final casosService = Provider.of<CasosService>(context);
    final summaries = casosService.filteredProvinceSummaries;
    final selectedProvince = casosService.provinciasFiltro.isEmpty
        ? 'Todas'
        : casosService.provinciasFiltro.first;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa de Casos'),
        backgroundColor: const Color(0xFF0A2342),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedProvince,
                icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                dropdownColor: const Color(0xFF0A2342),
                style: const TextStyle(color: Colors.white, fontSize: 16),
                onChanged: (String? newValue) {
                  if (newValue != null) {
                    if (newValue == 'Todas') {
                      casosService.setProvinciasFiltro([]);
                    } else {
                      casosService.setProvinciasFiltro([newValue]);
                    }
                  }
                },
                items:
                    _allProvinces.map<DropdownMenuItem<String>>((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
      body: MapScreen(summaries: summaries, selectedMetric: selectedMetric),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pop(context);
        },
        child: const Icon(Icons.arrow_back),
      ),
    );
  }
}
