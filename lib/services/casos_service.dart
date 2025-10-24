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

  List<CasoDisciplinario> get casosFiltradosPorFecha {
    if (_selectedDateRange == null) {
      return _casosDisciplinarios;
    }
    return _casosDisciplinarios.where((caso) {
      if (caso.fechaRegistro == null) return false;
      // Ensure the comparison is inclusive of start and end dates.
      return (caso.fechaRegistro!.isAtSameMomentAs(_selectedDateRange!.start) ||
              caso.fechaRegistro!.isAfter(_selectedDateRange!.start)) &&
          (caso.fechaRegistro!.isAtSameMomentAs(_selectedDateRange!.end) ||
              caso.fechaRegistro!.isBefore(_selectedDateRange!.end));
    }).toList();
  }

  List<CasoGeografico> get casosGeograficos => _casosGeograficos;
  List<CasoGeografico> get filteredCasosGeograficos =>
      _filteredCasosGeograficos;
  List<String> get provinciasFiltro => _provinciasFiltro;
  String? get selectedProvinciaMapa => _selectedProvinciaMapa;
  int? get casosProvinciaSeleccionada => _casosProvinciaSeleccionada;
  bool get mostrarAlertaProvinciaSinDatos => _mostrarAlertaProvinciaSinDatos;
  String? get provinciaSinDatos => _provinciaSinDatos;
  String? get provinciaBarChart => _selectedProvinciaBarChart;
  String? get selectedProvinciaGraficoCircular =>
      _selectedProvinciaGraficoCircular;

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
      debugPrint(
          'CasosService: Fetched ${provinceSummaries.length} province summaries.');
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
      final index =
          _casosDisciplinarios.indexWhere((c) => c.id == updatedCaso.id);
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
  void setPeriodo(String periodo) {
    final now = DateTime.now();
    DateTime start;
    DateTime end = now;

    switch (periodo) {
      case 'Últimos 7 días':
        start = now.subtract(const Duration(days: 7));
        break;
      case 'Últimos 30 días':
        start = now.subtract(const Duration(days: 30));
        break;
      case 'Último Trimestre':
        start = DateTime(now.year, now.month - 3, now.day);
        break;
      case 'Último Año':
        start = DateTime(now.year - 1, now.month, now.day);
        break;
      default:
        if (periodo.startsWith('Año ')) {
          final year = int.tryParse(periodo.substring(4));
          if (year != null) {
            start = DateTime(year, 1, 1);
            end = DateTime(year, 12, 31, 23, 59, 59);
          } else {
            _selectedDateRange = null;
            notifyListeners();
            return;
          }
        } else {
          _selectedDateRange = null;
          notifyListeners();
          return;
        }
    }
    _selectedDateRange = DateTimeRange(start: start, end: end);
    notifyListeners();
  }

  void _sincronizarCasosGeograficos() {
    final random = Random();
    _casosGeograficos = _casosDisciplinarios
        .where((caso) => caso.fechaRegistro != null)
        .map((caso) {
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
      final isTipoFaltaMatch =
          _selectedTipoFalta == null || _selectedTipoFalta == caso.tipoFalta;
      final isDateMatch = _selectedDateRange == null ||
          (caso.fechaCaso.isAfter(_selectedDateRange!.start) &&
              caso.fechaCaso.isBefore(_selectedDateRange!.end));
      final isProvinciaMatch = _provinciasFiltro.isEmpty ||
          _provinciasFiltro.contains('Todas') ||
          _provinciasFiltro.contains(caso.provincia);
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
      if (!casosFiltradosPorFecha.any((c) => c.provincia == provincia)) {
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
  int get totalCasos => casosFiltradosPorFecha.length;
  int get casosActivos =>
      casosFiltradosPorFecha.where((c) => c.estado == 'Activo').length;
  int get casosSuspendidos =>
      casosFiltradosPorFecha.where((c) => c.estado == 'Suspendido').length;
  int get casosCerrados =>
      casosFiltradosPorFecha.where((c) => c.estado == 'Cerrado').length;
  int get casosJudicializados =>
      casosFiltradosPorFecha.where((c) => c.estado == 'Judicializado').length;

  double get duracionPromedioCasosCerrados {
    final casosCerradosConFechas = casosFiltradosPorFecha.where((caso) =>
        caso.estado == 'Cerrado' &&
        caso.fechaInicio != null &&
        caso.fechaCierre != null);

    if (casosCerradosConFechas.isEmpty) {
      return 0.0;
    }

    final totalDias = casosCerradosConFechas.fold<int>(0, (sum, caso) {
      final duration = caso.fechaCierre!.difference(caso.fechaInicio!);
      return sum + duration.inDays;
    });

    return totalDias / casosCerradosConFechas.length;
  }

  Map<String, Map<String, int>> get getTasaResolucionCreacionMensual {
    final Map<String, Map<String, int>> monthlyData = {};
    final DateFormat formatter = DateFormat('yyyy-MM');

    // Use the globally filtered list of cases
    for (final caso in casosFiltradosPorFecha) {
      // Count created cases
      if (caso.fechaRegistro != null) {
        final monthKey = formatter.format(caso.fechaRegistro!);
        monthlyData.putIfAbsent(monthKey, () => {'creados': 0, 'cerrados': 0});
        monthlyData[monthKey]!['creados'] =
            monthlyData[monthKey]!['creados']! + 1;
      }

      // Count closed cases
      if (caso.estado == 'Cerrado' && caso.fechaCierre != null) {
        final monthKey = formatter.format(caso.fechaCierre!);
        monthlyData.putIfAbsent(monthKey, () => {'creados': 0, 'cerrados': 0});
        monthlyData[monthKey]!['cerrados'] =
            monthlyData[monthKey]!['cerrados']! + 1;
      }
    }
    return monthlyData;
  }

  List<FlSpot> get tendenciaBacklog {
    final monthlyData = getTasaResolucionCreacionMensual;
    if (monthlyData.isEmpty) {
      return [];
    }

    final sortedMonths = monthlyData.keys.toList()..sort();
    final List<FlSpot> spots = [];
    double cumulativeBacklog = 0;

    for (int i = 0; i < sortedMonths.length; i++) {
      final month = sortedMonths[i];
      final created = monthlyData[month]!['creados']!;
      final closed = monthlyData[month]!['cerrados']!;
      cumulativeBacklog += (created - closed);

      spots.add(
          FlSpot(i.toDouble(), cumulativeBacklog > 0 ? cumulativeBacklog : 0));
    }

    return spots;
  }

  List<String> get insights {
    if (_selectedDateRange == null) {
      return []; // No insights if no period is selected
    }

    final List<String> generatedInsights = [];

    // 1. Define the previous period
    final currentDuration =
        _selectedDateRange!.end.difference(_selectedDateRange!.start);
    final previousEnd =
        _selectedDateRange!.start.subtract(const Duration(days: 1));
    final previousStart = previousEnd.subtract(currentDuration);
    final previousDateRange =
        DateTimeRange(start: previousStart, end: previousEnd);

    // 2. Get data for both periods
    final currentCases = casosFiltradosPorFecha;
    final previousCases = _casosDisciplinarios.where((caso) {
      if (caso.fechaRegistro == null) return false;
      return !caso.fechaRegistro!.isBefore(previousDateRange.start) &&
          !caso.fechaRegistro!.isAfter(previousDateRange.end);
    }).toList();

    if (previousCases.isEmpty) {
      return ["No hay datos del período anterior para comparar."];
    }

    // 3. Calculate KPIs for both periods
    final activeCasesCurrent =
        currentCases.where((c) => c.estado == 'Activo').length;
    final activeCasesPrevious =
        previousCases.where((c) => c.estado == 'Activo').length;

    final avgDurationCurrent = duracionPromedioCasosCerrados;

    final closedPrevious = previousCases.where((c) =>
        c.estado == 'Cerrado' &&
        c.fechaInicio != null &&
        c.fechaCierre != null);
    double avgDurationPrevious = 0.0;
    if (closedPrevious.isNotEmpty) {
      final totalDias = closedPrevious.fold<int>(0,
          (sum, c) => sum + c.fechaCierre!.difference(c.fechaInicio!).inDays);
      avgDurationPrevious = totalDias / closedPrevious.length;
    }

    // 4. Generate Insight Strings
    final activeCasesChange = activeCasesCurrent - activeCasesPrevious;
    if (activeCasesPrevious > 0 && activeCasesChange != 0) {
      double percentageChange = (activeCasesChange / activeCasesPrevious) * 100;
      if (activeCasesChange > 0) {
        generatedInsights.add(
            "⚠️ El número de casos 'Activos' ha aumentado un ${percentageChange.toStringAsFixed(0)}%.");
      } else {
        generatedInsights.add(
            "✅ El número de casos 'Activos' ha disminuido un ${(-percentageChange).toStringAsFixed(0)}%.");
      }
    } else if (activeCasesChange > 0) {
      generatedInsights.add(
          "⚠️ Se han abierto $activeCasesCurrent casos activos este período.");
    }

    if (avgDurationCurrent > 0 && avgDurationPrevious > 0) {
      final durationChange = avgDurationCurrent - avgDurationPrevious;
      if (durationChange.abs() > 0.5) {
        // Only show if change is significant
        if (durationChange > 0) {
          generatedInsights.add(
              "⚠️ La duración promedio ha aumentado en ${durationChange.toStringAsFixed(0)} días.");
        } else {
          generatedInsights.add(
              "✅ La duración promedio ha disminuido en ${(-durationChange).toStringAsFixed(0)} días.");
        }
      }
    }

    if (generatedInsights.isEmpty) {
      generatedInsights
          .add("Sin cambios significativos detectados en este período.");
    }

    return generatedInsights;
  }

  Map<String, ProvinciaMetrics> get provinciaMetrics {
    final Map<String, List<CasoDisciplinario>> casosPorProvincia = {};

    // Agrupar casos por provincia
    for (final caso in casosFiltradosPorFecha) {
      if (!casosPorProvincia.containsKey(caso.provincia)) {
        casosPorProvincia[caso.provincia] = [];
      }
      casosPorProvincia[caso.provincia]!.add(caso);
    }

    final Map<String, ProvinciaMetrics> metricsMap = {};

    casosPorProvincia.forEach((provincia, casos) {
      final totalCasos = casos.length;

      // Calcular Tasa de Criticalidad
      final casosCriticos = casos
          .where((c) => c.estado == 'Suspendido' || c.estado == 'Judicializado')
          .length;
      final tasaCriticalidad =
          totalCasos > 0 ? (casosCriticos / totalCasos) * 100 : 0.0;

      // Calcular Duración Promedio
      final casosCerradosConFechas = casos.where((c) =>
          c.estado == 'Cerrado' &&
          c.fechaInicio != null &&
          c.fechaCierre != null);
      double duracionPromedio = 0.0;
      if (casosCerradosConFechas.isNotEmpty) {
        final totalDias = casosCerradosConFechas.fold<int>(0,
            (sum, c) => sum + c.fechaCierre!.difference(c.fechaInicio!).inDays);
        duracionPromedio = totalDias / casosCerradosConFechas.length;
      }

      metricsMap[provincia] = ProvinciaMetrics(
        provincia: provincia,
        totalCasos: totalCasos,
        tasaCriticalidad: tasaCriticalidad,
        duracionPromedio: duracionPromedio,
      );
    });

    return metricsMap;
  }

  int get totalCasosGeograficos => _filteredCasosGeograficos.length;
  int get casosActivosGeograficos =>
      _filteredCasosGeograficos.where((c) => c.estadoCaso == 'Activo').length;
  int get casosSuspendidosGeograficos => _filteredCasosGeograficos
      .where((c) => c.estadoCaso == 'Suspendido')
      .length;
  int get casosCerradosGeograficos =>
      _filteredCasosGeograficos.where((c) => c.estadoCaso == 'Cerrado').length;
  int get casosJudicializadosGeograficos => _filteredCasosGeograficos
      .where((c) => c.estadoCaso == 'Judicializado')
      .length;

  String _calcularTendenciaSimulada(int valorActual) {
    if (valorActual == 0) return "+0%";
    final random = Random();
    final cambio = random.nextInt(20) - 5;
    return cambio >= 0 ? "+$cambio%" : "$cambio%";
  }

  String get tendenciaTotalCasos => _calcularTendenciaSimulada(totalCasos);
  String get tendenciaCasosActivos => _calcularTendenciaSimulada(casosActivos);
  String get tendenciaCasosSuspendidos =>
      _calcularTendenciaSimulada(casosSuspendidos);
  String get tendenciaCasosCerrados =>
      _calcularTendenciaSimulada(casosCerrados);
  String get tendenciaCasosJudicializados =>
      _calcularTendenciaSimulada(casosJudicializados);
  String get tendenciaCasosGeograficos =>
      _calcularTendenciaSimulada(totalCasosGeograficos);

  // --- CHART DATA PREPARATION ---
  List<ProvinciaSummary> get filteredProvinceSummaries {
    if (_provinciasFiltro.isEmpty || _provinciasFiltro.contains('Todas')) {
      return provinceSummaries;
    }
    return provinceSummaries
        .where((summary) => _provinciasFiltro.contains(summary.provincia))
        .toList();
  }

  Map<String, dynamic> getDatosGraficoKPIs() {
    final List<String> labels = [
      'Activos',
      'Suspendidos',
      'Cerrados',
      'Judicializados'
    ];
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
      'maxY': values.isEmpty
          ? 10.0
          : (values.reduce((a, b) => a > b ? a : b) + 2)
              .clamp(10.0, double.infinity),
    };
  }

  Map<String, dynamic> getDatosGraficoBarras() {
    List<CasoDisciplinario> casosFiltrados =
        casosFiltradosPorFecha.where((caso) {
      final isProvinciaMatch = _selectedProvinciaBarChart == null ||
          _selectedProvinciaBarChart == 'Todas' ||
          _selectedProvinciaBarChart == caso.provincia;
      return isProvinciaMatch;
    }).toList();
    Map<String, int> casosPorProvincia = {};
    for (var caso in casosFiltrados) {
      casosPorProvincia.update(caso.provincia, (value) => value + 1,
          ifAbsent: () => 1);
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
      'maxY': casosPorProvincia.values.isEmpty
          ? 10.0
          : (casosPorProvincia.values
                      .reduce((a, b) => a > b ? a : b)
                      .toDouble() +
                  2)
              .clamp(10.0, double.infinity),
    };
  }

  Map<String, dynamic> getDatosGraficoCircular() {
    List<CasoDisciplinario> casosFiltrados;
    if (_selectedProvinciaGraficoCircular == null ||
        _selectedProvinciaGraficoCircular == 'Todas') {
      casosFiltrados = casosFiltradosPorFecha;
    } else {
      casosFiltrados = casosFiltradosPorFecha
          .where((c) => c.provincia == _selectedProvinciaGraficoCircular)
          .toList();
    }
    if (casosFiltrados.isEmpty) {
      return {
        'tieneDatos': false,
        'sections': <PieChartSectionData>[],
        'totalCasos': 0,
        'casosPorTipoFalta': {'Muy Grave': 0, 'Grave': 0, 'Leve': 0}
      };
    }
    Map<String, int> casosPorTipoFalta = {};
    for (var caso in casosFiltrados) {
      casosPorTipoFalta.update(caso.tipoFalta, (value) => value + 1,
          ifAbsent: () => 1);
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
          titleStyle: const TextStyle(
              fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
        ),
      );
    }
    return {
      'tieneDatos': true,
      'sections': sections,
      'totalCasos': casosFiltrados.length,
      'casosPorTipoFalta': casosPorTipoFalta
    };
  }

  Map<String, dynamic> getDatosGraficoBarrasDireccionesOperativas() {
    List<CasoDisciplinario> casosFiltrados =
        casosFiltradosPorFecha.where((caso) {
      final isProvinciaMatch = _selectedProvinciaBarChart == null ||
          _selectedProvinciaBarChart == 'Todas' ||
          _selectedProvinciaBarChart == caso.provincia;
      return isProvinciaMatch;
    }).toList();
    Map<String, int> casosPorDireccionOperativa = {};
    for (var caso in casosFiltrados) {
      casosPorDireccionOperativa.update(
          caso.direccionOperativa, (value) => value + 1,
          ifAbsent: () => 1);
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
      'maxY': casosPorDireccionOperativa.values.isEmpty
          ? 10.0
          : (casosPorDireccionOperativa.values
                      .reduce((a, b) => a > b ? a : b)
                      .toDouble() +
                  2)
              .clamp(10.0, double.infinity),
    };
  }

  Color _getColorForBarChart(int index) {
    final List<Color> coloresCorporativos = [
      Color(0xFF0A2342),
      Color(0xFF2E5A87),
      Color(0xFF1A7F64),
      Color(0xFF2E8B57),
    ];
    return coloresCorporativos[index % coloresCorporativos.length];
  }

  List<MonthlyCaseMetrics> getDatosGraficoColumnasAgrupadas() {
    if (casosFiltradosPorFecha.isEmpty) return [];
    Map<String, Map<String, int>> casosPorMes = {};
    for (var caso in casosFiltradosPorFecha) {
      if (caso.fechaRegistro != null) {
        String mesKey = DateFormat('yyyy-MM').format(caso.fechaRegistro!);
        casosPorMes.putIfAbsent(
            mesKey,
            () => {
                  'Total de Casos': 0,
                  'Activos': 0,
                  'Suspendidos': 0,
                  'Cerrados': 0,
                  'Judicializados': 0,
                });
        casosPorMes[mesKey]!['Total de Casos'] =
            (casosPorMes[mesKey]!['Total de Casos'] ?? 0) + 1;
        casosPorMes[mesKey]![caso.estado] =
            (casosPorMes[mesKey]![caso.estado] ?? 0) + 1;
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
