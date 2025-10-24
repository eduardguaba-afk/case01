import 'package:intl/intl.dart';

class CasoDisciplinario {
  final String? id;
  final String numeroCaso;
  final String nombreFuncionario;
  final String? numeroCedula; // <-- AÑADIDO
  final String cargoFuncionario;
  final String unidad;
  final String provincia;
  final String tipoFalta;
  final String sancion;
  final String direccionOperativa;
  final DateTime? fechaRegistro;
  final DateTime? fechaCierre;
  final String estado;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? userId;
  final DateTime? fechaInicio;
  final String? investigadorAsignado; // <-- AÑADIDO
  final int? tiempoAsignado; // <-- AÑADIDO
  final double? duracionEnDias;

  CasoDisciplinario({
    this.id,
    required this.numeroCaso,
    required this.nombreFuncionario,
    this.numeroCedula, // <-- AÑADIDO
    required this.cargoFuncionario,
    required this.unidad,
    required this.provincia,
    required this.tipoFalta,
    required this.sancion,
    required this.direccionOperativa,
    this.fechaRegistro,
    this.fechaCierre,
    required this.estado,
    this.createdAt,
    this.updatedAt,
    this.userId,
    this.fechaInicio,
    this.investigadorAsignado, // <-- AÑADIDO
    this.tiempoAsignado, // <-- AÑADIDO
    this.duracionEnDias,
  });

  int? get diasTranscurridos {
    if (fechaInicio != null && fechaCierre == null) {
      return DateTime.now().difference(fechaInicio!).inDays;
    }
    return tiempoAsignado;
  }

  factory CasoDisciplinario.fromJson(Map<String, dynamic> json) {
    DateTime? _toDate(dynamic v) {
      if (v == null) return null;
      if (v is DateTime) return v;
      if (v is String) {
        // Try ISO 8601 format first (default and most common)
        try {
          return DateTime.parse(v);
        } catch (_) {}
        // Try common database timestamp format without timezone
        try {
          return DateFormat("yyyy-MM-dd HH:mm:ss").parse(v);
        } catch (_) {}
        // If all parsing attempts fail, log it and return null
        print('DEBUG: Failed to parse date string: $v');
        return null;
      }
      // If it's not a String, DateTime, or null, we can't handle it.
      return null;
    }

    return CasoDisciplinario(
      id: json['id']?.toString(),
      numeroCaso: json['numero_caso'] as String? ??
          (json['numeroCaso'] as String? ?? ''),
      nombreFuncionario: json['nombre_funcionario'] as String? ??
          (json['nombreFuncionario'] as String? ?? ''),
      numeroCedula: json['numero_cedula'] as String? ?? '', // <-- AÑADIDO
      cargoFuncionario: json['cargo_funcionario'] as String? ??
          (json['cargoFuncionario'] as String? ?? ''),
      unidad: json['unidad'] as String? ?? '',
      provincia: json['provincia'] as String? ?? '',
      tipoFalta:
          json['tipo_falta'] as String? ?? (json['tipoFalta'] as String? ?? ''),
      sancion: json['sancion'] as String? ?? '',
      direccionOperativa: json['direccion_operativa'] as String? ??
          (json['direccionOperativa'] as String? ?? ''),
      fechaRegistro: _toDate(json['fecha_registro']),
      fechaCierre: _toDate(json['fecha_cierre']),
      estado: json['estado'] as String? ?? 'Pendiente',
      createdAt: _toDate(json['created_at']),
      updatedAt: _toDate(json['updated_at']),
      userId: json['user_id']?.toString(),
      fechaInicio: _toDate(json['fecha_inicio']),
      investigadorAsignado:
          json['investigador_asignado'] as String?, // <-- AÑADIDO
      tiempoAsignado: (json['tiempo_asignado'] as num?)?.toInt(), // <-- AÑADIDO
      duracionEnDias: (json['duracion_en_dias'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    String? _iso(DateTime? dt) =>
        dt == null ? null : dt.toUtc().toIso8601String();

    return {
      if (id != null) 'id': id,
      'numero_caso': numeroCaso,
      'nombre_funcionario': nombreFuncionario,
      'numero_cedula': numeroCedula, // <-- AÑADIDO
      'cargo_funcionario': cargoFuncionario,
      'unidad': unidad,
      'provincia': provincia,
      'tipo_falta': tipoFalta,
      'sancion': sancion,
      'direccion_operativa': direccionOperativa,
      'fecha_registro': _iso(fechaRegistro),
      'fecha_cierre': _iso(fechaCierre),
      'estado': estado,
      if (userId != null) 'user_id': userId,
      'fecha_inicio': _iso(fechaInicio),
      'investigador_asignado': investigadorAsignado, // <-- AÑADIDO
      'tiempo_asignado': tiempoAsignado, // <-- AÑADIDO
    };
  }

  String get fechaRegistroFormatted {
    if (fechaRegistro == null) return '';
    return DateFormat('dd/MM/yyyy').format(fechaRegistro!.toLocal());
  }

  String get fechaCierreFormatted {
    if (fechaCierre == null) return '';
    return DateFormat('dd/MM/yyyy').format(fechaCierre!.toLocal());
  }

  String get fechaInicioFormatted {
    if (fechaInicio == null) return '';
    return DateFormat('dd/MM/yyyy').format(fechaInicio!.toLocal());
  }

  // Para compatibilidad con código existente
  String get fecha => fechaRegistroFormatted;

  CasoDisciplinario copyWith({
    String? id,
    String? numeroCaso,
    String? nombreFuncionario,
    String? numeroCedula, // <-- AÑADIDO
    String? cargoFuncionario,
    String? unidad,
    String? provincia,
    String? tipoFalta,
    String? sancion,
    String? direccionOperativa,
    DateTime? fechaRegistro,
    DateTime? fechaCierre,
    String? estado,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
    DateTime? fechaInicio,
    String? investigadorAsignado, // <-- AÑADIDO
    int? tiempoAsignado, // <-- AÑADIDO
    double? duracionEnDias,
  }) {
    return CasoDisciplinario(
      id: id ?? this.id,
      numeroCaso: numeroCaso ?? this.numeroCaso,
      nombreFuncionario: nombreFuncionario ?? this.nombreFuncionario,
      numeroCedula: numeroCedula ?? this.numeroCedula, // <-- AÑADIDO
      cargoFuncionario: cargoFuncionario ?? this.cargoFuncionario,
      unidad: unidad ?? this.unidad,
      provincia: provincia ?? this.provincia,
      tipoFalta: tipoFalta ?? this.tipoFalta,
      sancion: sancion ?? this.sancion,
      direccionOperativa: direccionOperativa ?? this.direccionOperativa,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
      fechaCierre: fechaCierre ?? this.fechaCierre,
      estado: estado ?? this.estado,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
      fechaInicio: fechaInicio ?? this.fechaInicio,
      investigadorAsignado:
          investigadorAsignado ?? this.investigadorAsignado, // <-- AÑADIDO
      tiempoAsignado: tiempoAsignado ?? this.tiempoAsignado, // <-- AÑADIDO
      duracionEnDias: duracionEnDias ?? this.duracionEnDias,
    );
  }

  @override
  String toString() {
    return 'CasoDisciplinario(id: $id, numeroCaso: $numeroCaso, nombreFuncionario: $nombreFuncionario, provincia: $provincia, estado: $estado, userId: $userId)';
  }
}

class CasoGeografico {
  final String idCaso;
  final String provincia;
  final String tipoFalta;
  final DateTime fechaCaso;
  final String estadoCaso;
  final String medida;
  final int duracionDias;
  final String gravedad;

  CasoGeografico({
    required this.idCaso,
    required this.provincia,
    required this.tipoFalta,
    required this.fechaCaso,
    required this.estadoCaso,
    required this.medida,
    required this.duracionDias,
    required this.gravedad,
  });
}

class ProvinciaSummary {
  final String provincia;
  final int caseCount;
  final String predominantFalta;
  final DateTime? lastCaseDate;

  ProvinciaSummary({
    required this.provincia,
    required this.caseCount,
    required this.predominantFalta,
    this.lastCaseDate,
  });

  factory ProvinciaSummary.fromJson(Map<String, dynamic> json) {
    return ProvinciaSummary(
      provincia: json['provincia'] as String? ?? 'Desconocida',
      caseCount: (json['total_casos'] as num? ?? 0).toInt(),
      predominantFalta: json['faltas_predominantes'] as String? ?? 'N/A',
      lastCaseDate: json['ultima_fecha_registro'] != null
          ? DateTime.tryParse(json['ultima_fecha_registro'] as String)
          : null,
    );
  }
}

class ProvinciaMetrics {
  final String provincia;
  final int totalCasos;
  final double tasaCriticalidad;
  final double duracionPromedio;

  ProvinciaMetrics({
    required this.provincia,
    required this.totalCasos,
    required this.tasaCriticalidad,
    required this.duracionPromedio,
  });
}
