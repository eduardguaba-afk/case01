import 'dart:async';
import 'dart:math';

import 'package:casetrack/models.dart';
import 'package:casetrack/supabase_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// --- SERVICIO GLOBAL PARA COMPARTIR DATOS ENTRE PANTALLAS ---
class CasosService extends ChangeNotifier {
  final SupabaseService _supabaseService = SupabaseService();
  List<CasoGeografico> _casosGeograficos = [];
  List<CasoDisciplinario> _casosDisciplinarios = [];
  List<ProvinciaSummary> provinceSummaries = [];

  // --- ESTADO PARA FILTROS DE ANÁLISIS GEOGRÁFICO ---
  DateTimeRange? _selectedDateRange;
  String? _selectedTipoFalta;
  List<String> _provinciasFiltro = [];
  List<CasoGeografico> _filteredCasosGeograficos = [];

  // --- NUEVO: ESTADO PARA PROVINCIA SELECCIONADA EN MAPA ---
  String? _selectedProvinciaMapa;
  int? _casosProvinciaSeleccionada;

  // --- NUEVO: FILTRO AUTÓNOMO PARA GRÁFICO DE BARRAS ---
  String? _selectedProvinciaBarChart;

  // --- NUEVO: ESTADO PARA CONTROLAR NOTIFICACIONES DE PROVINCIAS SIN DATOS ---
  bool _mostrarAlertaProvinciaSinDatos = false;
  String? _provinciaSinDatos;

  // --- FILTRO SIMPLIFICADO PARA GRÁFICO CIRCULAR ---
  String? _selectedProvinciaGraficoCircular = 'Todas';

  List<CasoGeografico> get casosGeograficos => _casosGeograficos;
  List<CasoDisciplinario> get casosDisciplinarios => _casosDisciplinarios;

  // --- NUEVO: GETTERS PARA CONTROL DE ALERTAS ---
  bool get mostrarAlertaProvinciaSinDatos => _mostrarAlertaProvinciaSinDatos;
  String? get provinciaSinDatos => _provinciaSinDatos;

  // --- GETTER/SETTER PARA FILTRO DE GRÁFICO CIRCULAR ---
  String? get selectedProvinciaGraficoCircular => _selectedProvinciaGraficoCircular;

  void setSelectedProvinciaGraficoCircular(String? provincia) {
    _selectedProvinciaGraficoCircular = provincia;
    notifyListeners();
  }

  // Métodos para casos de AnalisisGeograficoScreen
  void setCasosGeograficos(List<CasoGeografico> nuevosCasos) {
    _casosGeograficos = nuevosCasos;
    notifyListeners();
  }

  void agregarCasoGeografico(CasoGeografico caso) {
    _casosGeograficos.add(caso);
    notifyListeners();
  }

  void actualizarCasoGeografico(CasoGeografico casoActualizado) {
    final index = _casosGeograficos.indexWhere((c) => c.idCaso == casoActualizado.idCaso);
    if (index != -1) {
      _casosGeograficos[index] = casoActualizado;
      notifyListeners();
    }
  }

  void eliminarCasoGeografico(String idCaso) {
    _casosGeograficos.removeWhere((c) => c.idCaso == idCaso);
    notifyListeners();
  }

  // Métodos para casos de PanelDeControlScreen
  void setCasosDisciplinarios(List<CasoDisciplinario> nuevosCasos) {
    // Evitar que la lista se borre si los nuevos casos están vacíos.
    if (nuevosCasos.isEmpty) {
      notifyListeners();
      return;
    }
    _casosDisciplinarios = nuevosCasos;
    // Sincronizar automáticamente con casos geográficos
    _sincronizarCasosGeograficos();
    notifyListeners();
  }

  // CORREGIDO: Usar todos los casos para tener una visión completa
  Future<void> fetchCasos() async {
    try {
      // CORRECCIÓN: Se llama a un método que debe traer todos los casos, no solo los activos.
      final casos = await _supabaseService.getCasos(); 
      setCasosDisciplinarios(casos);
      await fetchProvinceSummaries();
    } catch (e) {
      debugPrint('Error al cargar casos: $e');
      notifyListeners();
    }
  }

  Future<void> fetchProvinceSummaries() async {
    try {
      provinceSummaries = await _supabaseService.getProvinceCaseSummary();
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching province summaries: $e');
    }
  }

  Future<void> addCaso(CasoDisciplinario caso) async {
    await _supabaseService.addCaso(caso);
    agregarCasoPanel(caso);
  }

  void agregarCasoPanel(CasoDisciplinario caso) {
    _casosDisciplinarios.insert(0, caso);
    _sincronizarCasosGeograficos();
    notifyListeners();
  }

  Future<void> actualizarCasoPanel(CasoDisciplinario casoActualizado) async {
    try {
      final updatedCaso = await _supabaseService.updateCaso(casoActualizado);
      if (updatedCaso != null) {
        final index = _casosDisciplinarios.indexWhere((c) => c.id == updatedCaso.id);
        if (index != -1) {
          _casosDisciplinarios[index] = updatedCaso;
          _sincronizarCasosGeograficos();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error al actualizar caso: $e');
      rethrow;
    }
  }

  // NUEVO MÉTODO: Eliminación suave con trazabilidad
  Future<void> softDeleteCaso(String numeroCaso, {String? motivo}) async {
    try {
      await _supabaseService.softDeleteCaso(numeroCaso);
      
      // Actualizar estado local inmediatamente
      _casosDisciplinarios.removeWhere((c) => c.numeroCaso == numeroCaso);
      _sincronizarCasosGeograficos();
      notifyListeners();

      debugPrint('Caso $numeroCaso marcado como eliminado');
    } catch (e) {
      debugPrint('Error en soft delete: $e');
      rethrow;
    }
  }

  // NUEVO MÉTODO REFACTORIZADO: Eliminación local sin Supabase
  void eliminarCasoLocal(String numeroCaso) {
    // Solo eliminación local sin operaciones en Supabase
    _casosDisciplinarios.removeWhere((c) => c.numeroCaso == numeroCaso);
    _sincronizarCasosGeograficos();
    notifyListeners();

    debugPrint('Caso $numeroCaso eliminado localmente');
  }

  // MÉTODO LEGADO (se mantiene por compatibilidad)
  void eliminarCasoPanel(String numeroCaso) {
    eliminarCasoLocal(numeroCaso);
  }

  void inicializarFiltros() {
    _aplicarFiltrosGeograficos();
  }

  // --- SINCRONIZACIÓN AUTOMÁTICA ENTRE AMBAS FUENTES DE DATOS ---
  void _sincronizarCasosGeograficos() {
    final random = Random();

    // Convertir todos los casos disciplinarios a casos geográficos
    _casosGeograficos = _casosDisciplinarios
        .where((casoPanel) => casoPanel.fechaRegistro != null)
        .map((casoPanel) {
      return CasoGeografico(
        idCaso: casoPanel.numeroCaso,
        provincia: casoPanel.provincia,
        tipoFalta: casoPanel.tipoFalta,
        fechaCaso: casoPanel.fechaRegistro!,
        estadoCaso: casoPanel.estado,
        medida: casoPanel.sancion,
        duracionDias: random.nextInt(90) + 5,
        gravedad: casoPanel.tipoFalta,
      );
    }).toList();

    // Inicializar rango de fechas si es la primera vez
    _selectedDateRange ??= _casosGeograficos.isNotEmpty
        ? DateTimeRange(
            start: _casosGeograficos.map((c) => c.fechaCaso).reduce((a, b) => a.isBefore(b) ? a : b),
            end: _casosGeograficos.map((c) => c.fechaCaso).reduce((a, b) => a.isAfter(b) ? a : b),
          )
        : DateTimeRange(
            start: DateTime.now().subtract(const Duration(days: 365)),
            end: DateTime.now(),
          );
    
    _aplicarFiltrosGeograficos();
  }

  // --- LÓGICA DE FILTRADO PARA ANÁLISIS GEOGRÁFICO ---
  DateTimeRange? get fechaFiltro => _selectedDateRange;
  String? get tipoFaltaFiltro => _selectedTipoFalta;
  List<String> get provinciasFiltro => _provinciasFiltro;
  List<CasoGeografico> get filteredCasosGeograficos => _filteredCasosGeograficos;

  List<ProvinciaSummary> get filteredProvinceSummaries {
    final Map<String, int> caseCounts = {};
    final Map<String, String> predominantFaults = {};
    final Map<String, DateTime> lastRegistered = {};
    final Map<String, List<String>> faultsByProvince = {};

    for (var record in _filteredCasosGeograficos) {
      final provincia = record.provincia;
      caseCounts[provincia] = (caseCounts[provincia] ?? 0) + 1;

      if (!lastRegistered.containsKey(provincia) || record.fechaCaso.isAfter(lastRegistered[provincia]!)) {
        lastRegistered[provincia] = record.fechaCaso;
      }

      if (!faultsByProvince.containsKey(provincia)) {
        faultsByProvince[provincia] = [];
      }
      faultsByProvince[provincia]!.add(record.tipoFalta);
    }

    faultsByProvince.forEach((provincia, faltas) {
      if (faltas.isNotEmpty) {
        final counts = faltas.fold<Map<String, int>>({}, (map, falta) {
          map[falta] = (map[falta] ?? 0) + 1;
          return map;
        });
        final predominant = counts.entries.reduce((a, b) => a.value > b.value ? a : b);
        predominantFaults[provincia] = predominant.key;
      }
    });

    final List<ProvinciaSummary> processedData = [];
    caseCounts.forEach((provincia, count) {
      processedData.add(ProvinciaSummary(
        provincia: provincia,
        caseCount: count,
        predominantFalta: predominantFaults[provincia] ?? 'N/A',
        lastCaseDate: lastRegistered[provincia],
      ));
    });

    return processedData;
  }

  // --- NUEVO: GETTERS PARA PROVINCIA SELECCIONADA EN MAPA ---
  String? get selectedProvinciaMapa => _selectedProvinciaMapa;
  int? get casosProvinciaSeleccionada => _casosProvinciaSeleccionada;

  // --- NUEVO: GETTER/SETTER PARA FILTRO AUTÓNOMO DE GRÁFICO DE BARRAS ---
  String? get provinciaBarChart => _selectedProvinciaBarChart;

  void setProvinciaBarChart(String? provincia) {
    _selectedProvinciaBarChart = provincia;
    
    // --- NUEVO: VERIFICAR SI LA PROVINCIA TIENE DATOS ---
    if (provincia != null && provincia != 'Todas') {
      final tieneDatos = _verificarSiProvinciaTieneDatos(provincia);
      if (!tieneDatos) {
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

  // --- NUEVO: MÉTODO PARA VERIFICAR SI UNA PROVINCIA TIENE DATOS ---
  bool _verificarSiProvinciaTieneDatos(String provincia) {
    return _casosDisciplinarios.any((caso) => caso.provincia == provincia);
  }

  // --- NUEVO: MÉTODO PARA OCULTAR ALERTA ---
  void ocultarAlertaProvinciaSinDatos() {
    _mostrarAlertaProvinciaSinDatos = false;
    _provinciaSinDatos = null;
    notifyListeners();
  }

  void clearFiltroBarChart() {
    _selectedProvinciaBarChart = null;
    _mostrarAlertaProvinciaSinDatos = false;
    _provinciaSinDatos = null;
    notifyListeners();
  }

  void setDateRangeFiltro(DateTimeRange newRange) {
    _selectedDateRange = newRange;
    _aplicarFiltrosGeograficos();
    notifyListeners();
  }

  void setTipoFaltaFiltro(String? tipoFalta) {
    _selectedTipoFalta = tipoFalta;
    _aplicarFiltrosGeograficos();
    notifyListeners();
  }

  void setProvinciasFiltro(List<String> provincias) {
    _provinciasFiltro = provincias;
    _aplicarFiltrosGeograficos();
    notifyListeners();
  }

  void clearFiltrosGeograficos() {
    _selectedDateRange = null;
    _selectedTipoFalta = null;
    setProvinciasFiltro([]);
  }

  // --- NUEVO: MÉTODO PARA SELECCIONAR PROVINCIA EN EL MAPA ---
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

  // --- NUEVO: MÉTODO PARA DESELECCIONAR PROVINCIA EN EL MAPA ---
  void deseleccionarProvinciaMapa() {
    _selectedProvinciaMapa = null;
    _casosProvinciaSeleccionada = null;
    setProvinciasFiltro([]);
  }

  // --- MÉTODOS PARA CÁLCULOS DE KPIs COMPARTIDOS (FUENTE ÚNICA) ---
  
  // KPIs basados en casos disciplinarios (fuente principal)
  int get totalCasos => _casosDisciplinarios.length;
  int get casosActivos => _casosDisciplinarios.where((caso) => caso.estado == 'Activo').length;
  int get casosSuspendidos => _casosDisciplinarios.where((caso) => caso.estado == 'Suspendido').length;
  int get casosCerrados => _casosDisciplinarios.where((caso) => caso.estado == 'Cerrado').length;
  int get casosJudicializados => _casosDisciplinarios.where((caso) => caso.estado == 'Judicializado').length;

  // KPIs basados en casos geográficos (derivados de la fuente principal)
  int get totalCasosGeograficos => _casosGeograficos.length;
  int get casosActivosGeograficos => _casosGeograficos.where((caso) => caso.estadoCaso == 'Activo').length;
  int get casosSuspendidosGeograficos => _casosGeograficos.where((caso) => caso.estadoCaso == 'Suspendido').length;
  int get casosCerradosGeograficos => _casosGeograficos.where((caso) => caso.estadoCaso == 'Cerrado').length;
  int get casosJudicializadosGeograficos => _casosGeograficos.where((caso) => caso.estadoCaso == 'Judicializado').length;

  // Método para obtener tendencias (basado en datos históricos simulados)
  String get tendenciaTotalCasos => _calcularTendenciaSimulada(totalCasos);
  String get tendenciaCasosActivos => _calcularTendenciaSimulada(casosActivos);
  String get tendenciaCasosSuspendidos => _calcularTendenciaSimulada(casosSuspendidos);
  String get tendenciaCasosCerrados => _calcularTendenciaSimulada(casosCerrados);
  String get tendenciaCasosJudicializados => _calcularTendenciaSimulada(casosJudicializados);

  String get tendenciaCasosGeograficos => _calcularTendenciaSimulada(totalCasosGeograficos);

  List<Map<String, dynamic>> get provinceCaseSummary {
    final Map<String, int> caseCounts = {};
    final Map<String, String> predominantFaults = {};
    final Map<String, DateTime> lastRegistered = {};
    final Map<String, List<String>> faultsByProvince = {};

    for (var record in _casosDisciplinarios) {
      final provincia = record.provincia;
      caseCounts[provincia] = (caseCounts[provincia] ?? 0) + 1;

      if (record.fechaRegistro != null) {
        if (!lastRegistered.containsKey(provincia) || record.fechaRegistro!.isAfter(lastRegistered[provincia]!)) {
          lastRegistered[provincia] = record.fechaRegistro!;
        }
      }

      if (!faultsByProvince.containsKey(provincia)) {
        faultsByProvince[provincia] = [];
      }
      faultsByProvince[provincia]!.add(record.tipoFalta);
    }

    faultsByProvince.forEach((provincia, faltas) {
      if (faltas.isNotEmpty) {
        final counts = faltas.fold<Map<String, int>>({}, (map, falta) {
          map[falta] = (map[falta] ?? 0) + 1;
          return map;
        });
        final predominant = counts.entries.reduce((a, b) => a.value > b.value ? a : b);
        predominantFaults[provincia] = predominant.key;
      }
    });

    final List<Map<String, dynamic>> processedData = [];
    caseCounts.forEach((provincia, count) {
      processedData.add({
        'provincia': provincia,
        'case_count': count,
        'predominant_fault': predominantFaults[provincia],
        'last_registered': lastRegistered[provincia],
      });
    });

    return processedData;
  }


  String _calcularTendenciaSimulada(int valorActual) {
    // Simular tendencia basada en el valor actual (para demostración)
    if (valorActual == 0) return "+0%";
    final random = Random();
    final cambio = random.nextInt(20) - 5; // Entre -5% y +15%
    return cambio >= 0 ? "+$cambio%" : "$cambio%";
  }

  void _aplicarFiltrosGeograficos() {
    _filteredCasosGeograficos = _casosGeograficos.where((caso) {
      final isTipoFaltaMatch = _selectedTipoFalta == null || _selectedTipoFalta == caso.tipoFalta;
      final isDateMatch = _selectedDateRange == null ||
          (caso.fechaCaso.isAfter(_selectedDateRange!.start) &&
              caso.fechaCaso.isBefore(_selectedDateRange!.end));
      final isProvinciaMatch = _provinciasFiltro.isEmpty || _provinciasFiltro.contains('Todas') || _provinciasFiltro.contains(caso.provincia);
      
      return isTipoFaltaMatch && isDateMatch && isProvinciaMatch;
    }).toList();
  }

  // --- NUEVO: MÉTODO PARA OBTENER DATOS DEL GRÁFICO DE BARRAS AUTÓNOMO ---
  Map<String, dynamic> getDatosGraficoBarras() {
    // Filtrar casos según el filtro autónomo del gráfico de barras
    List<CasoDisciplinario> casosFiltrados = _casosDisciplinarios.where((caso) {
      final isProvinciaMatch = _selectedProvinciaBarChart == null || 
          _selectedProvinciaBarChart == 'Todas' || 
          _selectedProvinciaBarChart == caso.provincia;
      
      return isProvinciaMatch;
    }).toList();

    // Agrupar por provincia
    Map<String, int> casosPorProvincia = {};
    for (var caso in casosFiltrados) {
      casosPorProvincia.update(
        caso.provincia, 
        (value) => value + 1, 
        ifAbsent: () => 1
      );
    }

    // Ordenar provincias alfabéticamente para consistencia
    List<String> provincias = casosPorProvincia.keys.toList();
    provincias.sort();

    // Preparar datos para el gráfico de barras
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
              borderRadius: BorderRadius.zero, // Bordes rectos
              color: _getColorForBarChart(i), // Colores corporativos
            ),
          ],
          showingTooltipIndicators: [0],
        ),
      );
    }

    return {
      'provincias': provincias,
      'barGroups': barGroups,
      'totalCasos': casosFiltrados.length,
      // CORRECCIÓN: Asegurar que maxY nunca sea 0.
      'maxY': casosPorProvincia.values.isEmpty 
          ? 10.0 
          : (casosPorProvincia.values.reduce((a, b) => a > b ? a : b).toDouble() + 2).clamp(10.0, double.infinity),
    };
  }

  // --- NUEVO: MÉTODO PARA OBTENER COLORES CORPORATIVOS ---
  Color _getColorForBarChart(int index) {
    // Colores corporativos: verde y azul institucional
    final List<Color> coloresCorporativos = [
      Color(0xFF0A2342), // Azul oscuro principal
      Color(0xFF2E5A87),
      Color(0xFF1A7F64), // Verde corporativo
      Color(0xFF2E8B57),
      Color(0xFF0A2342).withOpacity(0.8),
      Color(0xFF1A7F64).withOpacity(0.8),
    ];
    
    return coloresCorporativos[index % coloresCorporativos.length];
  }

  // --- NUEVO: MÉTODO PARA OBTENER DATOS DEL GRÁFICO CIRCULAR SIMPLIFICADO ---
  Map<String, dynamic> getDatosGraficoCircular() {
    List<CasoDisciplinario> casosFiltrados;

    // Filtrar por provincia seleccionada
    if (_selectedProvinciaGraficoCircular == null || _selectedProvinciaGraficoCircular == 'Todas') {
      casosFiltrados = _casosDisciplinarios;
    } else {
      casosFiltrados = _casosDisciplinarios.where((c) => c.provincia == _selectedProvinciaGraficoCircular).toList();
    }

    // Si no hay datos, retornar estructura vacía
    if (casosFiltrados.isEmpty) {
      return {
        'isGrouped': false,
        'sections': <PieChartSectionData>[],
        'totalCasos': 0,
        'casosPorTipoFalta': {'Muy Grave': 0, 'Grave': 0, 'Leve': 0},
        'tieneDatos': false,
      };
    }

    // Agrupar por tipo de falta
    Map<String, int> casosPorTipoFalta = {};
    for (var caso in casosFiltrados) {
      casosPorTipoFalta.update(
        caso.tipoFalta, 
        (value) => value + 1, 
        ifAbsent: () => 1
      );
    }

    // Preparar datos para el gráfico circular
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
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      );
    }

    return {
      'isGrouped': false,
      'sections': sections,
      'totalCasos': casosFiltrados.length,
      'casosPorTipoFalta': casosPorTipoFalta,
      'tieneDatos': casosFiltrados.isNotEmpty,
    };
  }

  // --- NUEVO: MÉTODO PARA OBTENER DATOS DEL GRÁFICO DE BARRAS POR DIRECCIÓN OPERATIVA ---
  Map<String, dynamic> getDatosGraficoBarrasDireccionesOperativas() {
    // Filtrar casos según el filtro autónomo del gráfico de barras (si existe)
    List<CasoDisciplinario> casosFiltrados = _casosDisciplinarios.where((caso) {
      final isProvinciaMatch = _selectedProvinciaBarChart == null || 
          _selectedProvinciaBarChart == 'Todas' || 
          _selectedProvinciaBarChart == caso.provincia;
      
      return isProvinciaMatch;
    }).toList();

    // Agrupar por dirección operativa
    Map<String, int> casosPorDireccionOperativa = {};
    for (var caso in casosFiltrados) {
      casosPorDireccionOperativa.update(
        caso.direccionOperativa, 
        (value) => value + 1, 
        ifAbsent: () => 1
      );
    }

    // Ordenar direcciones operativas alfabéticamente para consistencia
    List<String> direcciones = casosPorDireccionOperativa.keys.toList();
    direcciones.sort();

    // Preparar datos para el gráfico de barras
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
              borderRadius: BorderRadius.zero, // Bordes rectos
              color: _getColorForBarChartDireccionesOperativas(i), // Colores corporativos específicos
            ),
          ],
          showingTooltipIndicators: [0],
        ),
      );
    }

    return {
      'direcciones': direcciones,
      'barGroups': barGroups,
      'totalCasos': casosFiltrados.length,
      // CORRECCIÓN: Asegurar que maxY nunca sea 0.
      'maxY': casosPorDireccionOperativa.values.isEmpty 
          ? 10.0 
          : (casosPorDireccionOperativa.values.reduce((a, b) => a > b ? a : b).toDouble() + 2).clamp(10.0, double.infinity),
    };
  }

  // --- NUEVO: MÉTODO PARA OBTENER COLORES CORPORATIVOS PARA DIRECCIONES OPERATIVAS ---
  Color _getColorForBarChartDireccionesOperativas(int index) {
    // Colores corporativos institucionales - tonos azules y verdes oficiales
    final List<Color> coloresCorporativos = [
      Color(0xFF0A2342), // Azul oscuro principal
      Color(0xFF1A7F64), // Verde corporativo
      Color(0xFF2E5A87), // Azul medio
      Color(0xFF2E8B57), // Verde medio
      Color(0xFF003366), // Azul marino
      Color(0xFF1B5E20), // Verde oscuro
      Color(0xFF1565C0), // Azul brillante
      Color(0xFF2E7D32), // Verde institucional
      Color(0xFF0D47A1), // Azul profundo
      Color(0xFF1B5E20), // Verde forestal
      Color(0xFF1976D2), // Azul corporativo
      Color(0xFF388E3C), // Verde corporativo
      Color(0xFF0A2342).withOpacity(0.8), // Azul principal con opacidad
      Color(0xFF1A7F64).withOpacity(0.8), // Verde principal con opacidad
    ];
    
    return coloresCorporativos[index % coloresCorporativos.length];
  }

  Map<String, dynamic> getDatosGraficoLineas() {
    // Si no hay casos, retornar un estado vacío y seguro.
    if (_casosDisciplinarios.isEmpty) {
      return {
        'meses': <String>[],
        'series': <List<FlSpot>>[],
        'maxY': 10.0, // Un valor por defecto para que la gráfica no se rompa
      };
    }

    // 1. Agrupar casos por mes y año (formato YYYY-MM para ordenar)
    Map<String, Map<String, int>> casosPorMes = {};
    for (var caso in _casosDisciplinarios) {
      if (caso.fechaRegistro != null) {
        String mesKey = DateFormat('yyyy-MM').format(caso.fechaRegistro!);
        casosPorMes.putIfAbsent(mesKey, () => {
          'total': 0,
          'Activo': 0,
          'Suspendido': 0,
          'Cerrado': 0,
          'Judicializado': 0,
        });

        // Incrementar el contador del estado correspondiente
        casosPorMes[mesKey]!.update(caso.estado, (value) => value + 1, ifAbsent: () => 1);
        casosPorMes[mesKey]!.update('total', (value) => value + 1, ifAbsent: () => 1);
      }
    }

    // Ordenar los meses cronológicamente
    var mesesOrdenados = casosPorMes.keys.toList()..sort();

    // 2. Crear los puntos (spots) para la gráfica
    List<FlSpot> totalSpots = [];
    List<FlSpot> activosSpots = [];
    List<FlSpot> suspendidosSpots = [];
    List<FlSpot> cerradosSpots = [];
    List<FlSpot> judicializadosSpots = [];
    List<String> etiquetasMeses = [];
    double maxY = 0;

    for (int i = 0; i < mesesOrdenados.length; i++) {
      String mesKey = mesesOrdenados[i];
      final casosDelMes = casosPorMes[mesKey]!;

      double totalMes = (casosDelMes['total'] ?? 0).toDouble();
      double activosMes = (casosDelMes['Activo'] ?? 0).toDouble();
      double suspendidosMes = (casosDelMes['Suspendido'] ?? 0).toDouble();
      double cerradosMes = (casosDelMes['Cerrado'] ?? 0).toDouble();
      double judicializadosMes = (casosDelMes['Judicializado'] ?? 0).toDouble();

      if (totalMes > maxY) maxY = totalMes;
      if (activosMes > maxY) maxY = activosMes;
      if (suspendidosMes > maxY) maxY = suspendidosMes;
      if (cerradosMes > maxY) maxY = cerradosMes;
      if (judicializadosMes > maxY) maxY = judicializadosMes;

      double x = i.toDouble();
      totalSpots.add(FlSpot(x, totalMes));
      activosSpots.add(FlSpot(x, activosMes));
      suspendidosSpots.add(FlSpot(x, suspendidosMes));
      cerradosSpots.add(FlSpot(x, cerradosMes));
      judicializadosSpots.add(FlSpot(x, judicializadosMes));

      // Formatear etiqueta del mes (ej: 'Oct')
      etiquetasMeses.add(DateFormat.MMM('es').format(DateFormat('yyyy-MM').parse(mesKey)));
    }

    // 3. Crear las series para la gráfica
    List<List<FlSpot>> series = [
      totalSpots,
      activosSpots,
      cerradosSpots,
      suspendidosSpots,
      judicializadosSpots,
    ];

    if (maxY < 10) maxY = 10;

    return {
      'meses': etiquetasMeses,
      'series': series,
      'maxY': maxY * 1.1,
    };
  }

  // --- NUEVO: MÉTODO PARA OBTENER DATOS DEL GRÁFICO DE COLUMNAS AGRUPADAS ---
  List<MonthlyCaseMetrics> getDatosGraficoColumnasAgrupadas() {
    // Si no hay casos, retornar una lista vacía.
    if (_casosDisciplinarios.isEmpty) {
      return [];
    }

    // 1. Agrupar casos por mes y año (formato YYYY-MM para ordenar)
    Map<String, Map<String, int>> casosPorMes = {};
    for (var caso in _casosDisciplinarios) {
      if (caso.fechaRegistro != null) {
        String mesKey = DateFormat('yyyy-MM').format(caso.fechaRegistro!);
        casosPorMes.putIfAbsent(mesKey, () => {
          'Total de Casos': 0,
          'Activos': 0,
          'Suspendidos': 0,
          'Cerrados': 0,
          'Judicializados': 0,
        });

        casosPorMes[mesKey]!['Total de Casos'] = (casosPorMes[mesKey]!['Total de Casos'] ?? 0) + 1;
        casosPorMes[mesKey]![caso.estado] = (casosPorMes[mesKey]![caso.estado] ?? 0) + 1;
      }
    }

    // Ordenar los meses cronológicamente
    var mesesOrdenados = casosPorMes.keys.toList()..sort();

    // 2. Crear la lista de objetos MonthlyCaseMetrics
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
