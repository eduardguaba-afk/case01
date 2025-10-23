import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:casetrack/models.dart';
import 'package:casetrack/database_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class CasosService extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();
  List<CasoDisciplinario> _casosDisciplinarios = [];
  List<ProvinciaSummary> provinceSummaries = [];
  List<CasoGeografico> _casosGeograficos = [];
  List<CasoGeografico> _filteredCasosGeograficos = [];

  // State Management
  bool _isLoading = false;
  String? _errorMessage;

  // Filters & UI State
  DateTimeRange? _selectedDateRange;
  String? _selectedTipoFalta;
  List<String> _provinciasFiltro = [];
  String? _selectedProvinciaBarChart;
  String? _selectedProvinciaGraficoCircular = 'Todas';
  String? _selectedProvinciaMapa;
  int? _casosProvinciaSeleccionada;
  bool _mostrarAlertaProvinciaSinDatos = false;
  String? _provinciaSinDatos;

  // --- GETTERS ---
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<CasoDisciplinario> get casosDisciplinarios => _casosDisciplinarios;
  List<CasoGeografico> get casosGeograficos => _casosGeograficos;
  List<CasoGeografico> get filteredCasosGeograficos => _filteredCasosGeograficos;
  List<String> get provinciasFiltro => _provinciasFiltro;
  String? get selectedProvinciaMapa => _selectedProvinciaMapa;
  int? get casosProvinciaSeleccionada => _casosProvinciaSeleccionada;
  bool get mostrarAlertaProvinciaSinDatos => _mostrarAlertaProvinciaSinDatos;
  String? get provinciaSinDatos => _provinciaSinDatos;
  String? get provinciaBarChart => _selectedProvinciaBarChart;
  String? get selectedProvinciaGraficoCircular => _selectedProvinciaGraficoCircular;

  // --- DATA FETCHING ---
  Future<void> fetchCasos() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final casos = await _dbService.getCasos();
      _casosDisciplinarios = casos;
      _sincronizarCasosGeograficos();
      debugPrint('CasosService: Fetched ${casos.length} casos.');
      await fetchProvinceSummaries();
    } catch (e) {
      _errorMessage = e.toString();
      debugPrint('Error al cargar casos: $_errorMessage');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchProvinceSummaries() async {
    try {
      provinceSummaries = await _dbService.getProvinceCaseSummary();
      debugPrint('CasosService: Fetched ${provinceSummaries.length} province summaries.');
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching province summaries: $e');
    }
  }

  // --- CRUD OPERATIONS ---
  Future<void> addCaso(CasoDisciplinario caso) async {
    final newCaso = await _dbService.addCaso(caso);
    _casosDisciplinarios.insert(0, newCaso);
    _sincronizarCasosGeograficos();
    notifyListeners();
  }

  Future<void> actualizarCasoPanel(CasoDisciplinario casoActualizado) async {
    try {
      final updatedCaso = await _dbService.updateCaso(casoActualizado);
      final index = _casosDisciplinarios.indexWhere((c) => c.id == updatedCaso.id);
      if (index != -1) {
        _casosDisciplinarios[index] = updatedCaso;
        _sincronizarCasosGeograficos();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error al actualizar caso: $e');
      rethrow;
    }
  }

  void eliminarCasoLocal(String numeroCaso) {
    _casosDisciplinarios.removeWhere((c) => c.numeroCaso == numeroCaso);
    _sincronizarCasosGeograficos();
    notifyListeners();
    debugPrint('Caso $numeroCaso eliminado localmente');
  }

  // --- FILTERING AND UI LOGIC ---
  void _sincronizarCasosGeograficos() {
    final random = Random();
    _casosGeograficos = _casosDisciplinarios.where((caso) => caso.fechaRegistro != null).map((caso) {
      return CasoGeografico(
        idCaso: caso.numeroCaso,
        provincia: caso.provincia,
        tipoFalta: caso.tipoFalta,
        fechaCaso: caso.fechaRegistro!,
        estadoCaso: caso.estado,
        medida: caso.sancion,
        duracionDias: random.nextInt(90) + 5,
        gravedad: caso.tipoFalta,
      );
    }).toList();
    _aplicarFiltrosGeograficos();
  }

  void _aplicarFiltrosGeograficos() {
    _filteredCasosGeograficos = _casosGeograficos.where((caso) {
      final isTipoFaltaMatch = _selectedTipoFalta == null || _selectedTipoFalta == caso.tipoFalta;
      final isDateMatch = _selectedDateRange == null || (caso.fechaCaso.isAfter(_selectedDateRange!.start) && caso.fechaCaso.isBefore(_selectedDateRange!.end));
      final isProvinciaMatch = _provinciasFiltro.isEmpty || _provinciasFiltro.contains('Todas') || _provinciasFiltro.contains(caso.provincia);
      return isTipoFaltaMatch && isDateMatch && isProvinciaMatch;
    }).toList();
    notifyListeners();
  }

  void setProvinciasFiltro(List<String> provincias) {
    _provinciasFiltro = provincias;
    _aplicarFiltrosGeograficos();
  }
  
  void setProvinciaBarChart(String? provincia) {
    _selectedProvinciaBarChart = provincia;
    if (provincia != null && provincia != 'Todas') {
      if (!_casosDisciplinarios.any((c) => c.provincia == provincia)) {
        _mostrarAlertaProvinciaSinDatos = true;
        _provinciaSinDatos = provincia;
      } else {
        _mostrarAlertaProvinciaSinDatos = false;
        _provinciaSinDatos = null;
      }
    } else {
      _mostrarAlertaProvinciaSinDatos = false;
      _provinciaSinDatos = null;
    }
    notifyListeners();
  }

  void setSelectedProvinciaGraficoCircular(String? provincia) {
    _selectedProvinciaGraficoCircular = provincia;
    notifyListeners();
  }

  void inicializarFiltros() {
    _aplicarFiltrosGeograficos();
  }

  void clearFiltroBarChart() {
    _selectedProvinciaBarChart = null;
    _mostrarAlertaProvinciaSinDatos = false;
    _provinciaSinDatos = null;
    notifyListeners();
  }

  void ocultarAlertaProvinciaSinDatos() {
    _mostrarAlertaProvinciaSinDatos = false;
    _provinciaSinDatos = null;
    notifyListeners();
  }

  void seleccionarProvinciaMapa(String provincia, int cantidadCasos) {
    _selectedProvinciaMapa = provincia;
    _casosProvinciaSeleccionada = cantidadCasos;
    final newSelection = List<String>.from(_provinciasFiltro);
    if (newSelection.contains(provincia)) {
      newSelection.remove(provincia);
    } else {
      newSelection.add(provincia);
    }
    setProvinciasFiltro(newSelection);
  }

  void deseleccionarProvinciaMapa() {
    _selectedProvinciaMapa = null;
    _casosProvinciaSeleccionada = null;
    setProvinciasFiltro([]);
  }

  // --- KPI GETTERS ---
  int get totalCasos => _casosDisciplinarios.length;
  int get casosActivos => _casosDisciplinarios.where((c) => c.estado == 'Activo').length;
  int get casosSuspendidos => _casosDisciplinarios.where((c) => c.estado == 'Suspendido').length;
  int get casosCerrados => _casosDisciplinarios.where((c) => c.estado == 'Cerrado').length;
  int get casosJudicializados => _casosDisciplinarios.where((c) => c.estado == 'Judicializado').length;

  int get totalCasosGeograficos => _filteredCasosGeograficos.length;
  int get casosActivosGeograficos => _filteredCasosGeograficos.where((c) => c.estadoCaso == 'Activo').length;
  int get casosSuspendidosGeograficos => _filteredCasosGeograficos.where((c) => c.estadoCaso == 'Suspendido').length;
  int get casosCerradosGeograficos => _filteredCasosGeograficos.where((c) => c.estadoCaso == 'Cerrado').length;
  int get casosJudicializadosGeograficos => _filteredCasosGeograficos.where((c) => c.estadoCaso == 'Judicializado').length;

  String _calcularTendenciaSimulada(int valorActual) {
    if (valorActual == 0) return "+0%";
    final random = Random();
    final cambio = random.nextInt(20) - 5;
    return cambio >= 0 ? "+$cambio%" : "$cambio%";
  }

  String get tendenciaTotalCasos => _calcularTendenciaSimulada(totalCasos);
  String get tendenciaCasosActivos => _calcularTendenciaSimulada(casosActivos);
  String get tendenciaCasosSuspendidos => _calcularTendenciaSimulada(casosSuspendidos);
  String get tendenciaCasosCerrados => _calcularTendenciaSimulada(casosCerrados);
  String get tendenciaCasosJudicializados => _calcularTendenciaSimulada(casosJudicializados);
  String get tendenciaCasosGeograficos => _calcularTendenciaSimulada(totalCasosGeograficos);

  // --- CHART DATA PREPARATION ---
  List<ProvinciaSummary> get filteredProvinceSummaries {
    if (_provinciasFiltro.isEmpty || _provinciasFiltro.contains('Todas')) {
      return provinceSummaries;
    }
    return provinceSummaries.where((summary) => _provinciasFiltro.contains(summary.provincia)).toList();
  }

  Map<String, dynamic> getDatosGraficoKPIs() {
    final List<String> labels = ['Activos', 'Suspendidos', 'Cerrados', 'Judicializados'];
    final List<double> values = [
      casosActivos.toDouble(),
      casosSuspendidos.toDouble(),
      casosCerrados.toDouble(),
      casosJudicializados.toDouble(),
    ];
    final List<BarChartGroupData> barGroups = [];
    for (int i = 0; i < labels.length; i++) {
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: values[i],
              color: _getColorForBarChart(i + 1),
              width: 22,
              borderRadius: BorderRadius.zero,
            ),
          ],
        ),
      );
    }
    return {
      'labels': labels,
      'barGroups': barGroups,
      'maxY': values.isEmpty ? 10.0 : (values.reduce((a, b) => a > b ? a : b) + 2).clamp(10.0, double.infinity),
    };
  }

  Map<String, dynamic> getDatosGraficoBarras() {
    List<CasoDisciplinario> casosFiltrados = _casosDisciplinarios.where((caso) {
      final isProvinciaMatch = _selectedProvinciaBarChart == null || _selectedProvinciaBarChart == 'Todas' || _selectedProvinciaBarChart == caso.provincia;
      return isProvinciaMatch;
    }).toList();
    Map<String, int> casosPorProvincia = {};
    for (var caso in casosFiltrados) {
      casosPorProvincia.update(caso.provincia, (value) => value + 1, ifAbsent: () => 1);
    }
    List<String> provincias = casosPorProvincia.keys.toList()..sort();
    List<BarChartGroupData> barGroups = [];
    for (int i = 0; i < provincias.length; i++) {
      final provincia = provincias[i];
      final cantidad = casosPorProvincia[provincia]!;
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: cantidad.toDouble(),
              width: 22,
              borderRadius: BorderRadius.zero,
              color: _getColorForBarChart(i),
            ),
          ],
        ),
      );
    }
    return {
      'provincias': provincias,
      'barGroups': barGroups,
      'totalCasos': casosFiltrados.length,
      'maxY': casosPorProvincia.values.isEmpty ? 10.0 : (casosPorProvincia.values.reduce((a, b) => a > b ? a : b).toDouble() + 2).clamp(10.0, double.infinity),
    };
  }

  Map<String, dynamic> getDatosGraficoCircular() {
    List<CasoDisciplinario> casosFiltrados;
    if (_selectedProvinciaGraficoCircular == null || _selectedProvinciaGraficoCircular == 'Todas') {
      casosFiltrados = _casosDisciplinarios;
    } else {
      casosFiltrados = _casosDisciplinarios.where((c) => c.provincia == _selectedProvinciaGraficoCircular).toList();
    }
    if (casosFiltrados.isEmpty) {
      return {
        'tieneDatos': false,
        'sections': <PieChartSectionData>[], 'totalCasos': 0, 'casosPorTipoFalta': {'Muy Grave': 0, 'Grave': 0, 'Leve': 0}
      };
    }
    Map<String, int> casosPorTipoFalta = {};
    for (var caso in casosFiltrados) {
      casosPorTipoFalta.update(caso.tipoFalta, (value) => value + 1, ifAbsent: () => 1);
    }
    List<PieChartSectionData> sections = [];
    final tiposFalta = ['Muy Grave', 'Grave', 'Leve'];
    final colors = [Colors.red, Colors.orange, Colors.green];
    double total = casosFiltrados.length.toDouble();
    for (int i = 0; i < tiposFalta.length; i++) {
      final tipoFalta = tiposFalta[i];
      final cantidad = casosPorTipoFalta[tipoFalta] ?? 0;
      final double percentage = total > 0 ? (cantidad / total) * 100 : 0.0;
      sections.add(
        PieChartSectionData(
          color: colors[i],
          value: cantidad.toDouble(),
          title: '$cantidad\n(${percentage.toStringAsFixed(1)}%)',
          radius: 60,
          titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      );
    }
    return {
      'tieneDatos': true,
      'sections': sections, 'totalCasos': casosFiltrados.length, 'casosPorTipoFalta': casosPorTipoFalta
    };
  }

  Map<String, dynamic> getDatosGraficoBarrasDireccionesOperativas() {
    List<CasoDisciplinario> casosFiltrados = _casosDisciplinarios.where((caso) {
      final isProvinciaMatch = _selectedProvinciaBarChart == null || _selectedProvinciaBarChart == 'Todas' || _selectedProvinciaBarChart == caso.provincia;
      return isProvinciaMatch;
    }).toList();
    Map<String, int> casosPorDireccionOperativa = {};
    for (var caso in casosFiltrados) {
      casosPorDireccionOperativa.update(caso.direccionOperativa, (value) => value + 1, ifAbsent: () => 1);
    }
    List<String> direcciones = casosPorDireccionOperativa.keys.toList()..sort();
    List<BarChartGroupData> barGroups = [];
    for (int i = 0; i < direcciones.length; i++) {
      final direccion = direcciones[i];
      final cantidad = casosPorDireccionOperativa[direccion]!;
      barGroups.add(
        BarChartGroupData(
          x: i,
          barRods: [
            BarChartRodData(
              toY: cantidad.toDouble(),
              width: 22,
              borderRadius: BorderRadius.zero,
              color: _getColorForBarChart(i),
            ),
          ],
        ),
      );
    }
    return {
      'direcciones': direcciones,
      'barGroups': barGroups,
      'totalCasos': casosFiltrados.length,
      'maxY': casosPorDireccionOperativa.values.isEmpty ? 10.0 : (casosPorDireccionOperativa.values.reduce((a, b) => a > b ? a : b).toDouble() + 2).clamp(10.0, double.infinity),
    };
  }

  Color _getColorForBarChart(int index) {
    final List<Color> coloresCorporativos = [
      Color(0xFF0A2342), Color(0xFF2E5A87), Color(0xFF1A7F64), Color(0xFF2E8B57),
    ];
    return coloresCorporativos[index % coloresCorporativos.length];
  }

  List<MonthlyCaseMetrics> getDatosGraficoColumnasAgrupadas() {
    if (_casosDisciplinarios.isEmpty) return [];
    Map<String, Map<String, int>> casosPorMes = {};
    for (var caso in _casosDisciplinarios) {
      if (caso.fechaRegistro != null) {
        String mesKey = DateFormat('yyyy-MM').format(caso.fechaRegistro!);
        casosPorMes.putIfAbsent(mesKey, () => {
          'Total de Casos': 0, 'Activos': 0, 'Suspendidos': 0, 'Cerrados': 0, 'Judicializados': 0,
        });
        casosPorMes[mesKey]!['Total de Casos'] = (casosPorMes[mesKey]!['Total de Casos'] ?? 0) + 1;
        casosPorMes[mesKey]![caso.estado] = (casosPorMes[mesKey]![caso.estado] ?? 0) + 1;
      }
    }
    var mesesOrdenados = casosPorMes.keys.toList()..sort();
    List<MonthlyCaseMetrics> monthlyMetrics = [];
    for (String mesKey in mesesOrdenados) {
      final casosDelMes = casosPorMes[mesKey]!;
      monthlyMetrics.add(MonthlyCaseMetrics(
        month: DateFormat.MMM('es').format(DateFormat('yyyy-MM').parse(mesKey)),
        totalCases: (casosDelMes['Total de Casos'] ?? 0).toDouble(),
        activeCases: (casosDelMes['Activo'] ?? 0).toDouble(),
        closedCases: (casosDelMes['Cerrado'] ?? 0).toDouble(),
        suspendedCases: (casosDelMes['Suspendido'] ?? 0).toDouble(),
        judicializedCases: (casosDelMes['Judicializado'] ?? 0).toDouble(),
      ));
    }
    return monthlyMetrics;
  }
}

class MonthlyCaseMetrics {
  MonthlyCaseMetrics({
    required this.month,
    required this.totalCases,
    required this.activeCases,
    required this.closedCases,
    required this.suspendedCases,
    required this.judicializedCases,
  });
  final String month;
  final double totalCases;
  final double activeCases;
  final double closedCases;
  final double suspendedCases;
  final double judicializedCases;
}