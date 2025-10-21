import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:casetrack/services/casos_service.dart';

class ProvinceFilterDropdown extends StatelessWidget {
  const ProvinceFilterDropdown({super.key});

  final List<String> _provinces = const [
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
    final selectedProvinces = casosService.provinciasFiltro;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8.0),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: TextButton(
        onPressed: () => _showMultiSelect(context, casosService),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                selectedProvinces.isEmpty ? 'Todas las provincias' : selectedProvinces.join(', '),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }

  void _showMultiSelect(BuildContext context, CasosService casosService) async {
    final List<String> selectedProvinces = List.from(casosService.provinciasFiltro);

    await showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Seleccionar Provincias'),
          content: SingleChildScrollView(
            child: ListBody(
              children: _provinces.map((province) {
                return StatefulBuilder(
                  builder: (context, setState) {
                    final bool isSelected = selectedProvinces.contains(province);
                    return CheckboxListTile(
                      value: isSelected,
                      title: Text(province),
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (bool? value) {
                        setState(() {
                          if (value == true) {
                            selectedProvinces.add(province);
                          } else {
                            selectedProvinces.remove(province);
                          }
                        });
                      },
                    );
                  }
                );
              }).toList(),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Cancelar'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text('Aceptar'),
              onPressed: () {
                casosService.setProvinciasFiltro(selectedProvinces);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }
}
