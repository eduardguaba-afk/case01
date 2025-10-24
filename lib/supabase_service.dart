import 'dart:convert';
import 'dart:developer' as developer;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;
  final String _view = 'casos_con_duracion';
  final String _table = 'casos_disciplinarios';

  SupabaseService();

  // Helper para normalizar respuesta de select a List<Map<String,dynamic>>
  List<Map<String, dynamic>> _normalizeSelectResult(dynamic res) {
    if (res == null) return [];

    // Caso común: List de Map
    if (res is List) {
      return res.map<Map<String, dynamic>>((e) {
        if (e is Map<String, dynamic>) return e;
        if (e is Map) return Map<String, dynamic>.from(e);
        if (e is String) {
          try {
            final decoded = json.decode(e);
            if (decoded is Map) return Map<String, dynamic>.from(decoded);
          } catch (_) {}
        }
        return <String, dynamic>{};
      }).toList();
    }

    // maybeSingle devuelve Map
    if (res is Map) {
      return [Map<String, dynamic>.from(res)];
    }

    // Intento genérico por si la SDK devuelve tipos internos
    try {
      final asList = List<dynamic>.from(res);
      return asList.map<Map<String, dynamic>>((e) {
        if (e is Map<String, dynamic>) return e;
        if (e is Map) return Map<String, dynamic>.from(e);
        if (e is String) {
          try {
            final decoded = json.decode(e);
            if (decoded is Map) return Map<String, dynamic>.from(decoded);
          } catch (_) {}
        }
        return <String, dynamic>{};
      }).toList();
    } catch (_) {
      developer
          .log('Unable to normalize select result of type ${res.runtimeType}');
      return [];
    }
  }

  Future<List<CasoDisciplinario>> getCasos() async {
    try {
      final res = await _client
          .from(_view)
          .select()
          .order('created_at', ascending: false);
      final rows = _normalizeSelectResult(res);
      return rows.map((e) => CasoDisciplinario.fromJson(e)).toList();
    } catch (e, st) {
      developer.log('getCasos exception: ${e.runtimeType} - $e',
          stackTrace: st);
      rethrow;
    }
  }

  Future<List<CasoDisciplinario>> getCasosActivos() async {
    try {
      final res = await _client
          .from(_view)
          .select()
          .eq('eliminado', false)
          .order('fecha_registro', ascending: false);
      final rows = _normalizeSelectResult(res);
      return rows.map((e) => CasoDisciplinario.fromJson(e)).toList();
    } catch (e, st) {
      developer.log('getCasosActivos exception: ${e.runtimeType} - $e',
          stackTrace: st);
      rethrow;
    }
  }

  Future<CasoDisciplinario?> addCaso(CasoDisciplinario caso) async {
    try {
      final payload = Map<String, dynamic>.from(caso.toJson());
      payload.remove('id');

      final user = _client.auth.currentUser;
      if (user == null) {
        throw Exception(
            'Usuario no autenticado. No se puede crear caso sin user_id.');
      }
      final userId = user.id;
      payload['user_id'] = userId;

      if (!payload.containsKey('title') ||
          payload['title'] == null ||
          payload['title'].toString().isEmpty) {
        payload['title'] = caso.numeroCaso;
      }

      if (payload.containsKey('fecha_registro')) {
        final fr = payload['fecha_registro'];
        if (fr is DateTime) {
          payload['fecha_registro'] = fr.toUtc().toIso8601String();
        } else if (fr == null) {
          payload['fecha_registro'] = DateTime.now().toUtc().toIso8601String();
        }
      } else {
        payload['fecha_registro'] = DateTime.now().toUtc().toIso8601String();
      }

      developer.log('addCaso user_id: $userId',
          name: 'SupabaseService.addCaso');
      developer.log('addCaso payload keys: ${payload.keys.toList()}',
          name: 'SupabaseService.addCaso');

      final res =
          await _client.from(_table).insert(payload).select().maybeSingle();

      if (res == null) {
        throw Exception(
            'Insert returned no data. Revisa RLS/políticas o permisos.');
      }

      return CasoDisciplinario.fromJson(res);
    } catch (e, st) {
      developer.log('addCaso exception: ${e.runtimeType} - $e', stackTrace: st);
      // PostgrestException expone message/details/hint en esta versión
      try {
        if (e is PostgrestException) {
          developer.log('PostgrestException message: ${e.message}',
              name: 'SupabaseService.addCaso');
          developer.log('Details: ${e.details}',
              name: 'SupabaseService.addCaso');
          developer.log('Hint: ${e.hint}', name: 'SupabaseService.addCaso');
        }
      } catch (_) {}
      rethrow;
    }
  }

  Future<CasoDisciplinario?> updateCaso(CasoDisciplinario caso) async {
    final id = caso.id;
    if (id == null) throw Exception('updateCaso requires id');

    try {
      final payload = Map<String, dynamic>.from(caso.toJson());
      payload.remove('id');

      if (!payload.containsKey('title') ||
          payload['title'] == null ||
          payload['title'].toString().isEmpty) {
        payload['title'] = caso.numeroCaso;
      }

      final int? intId = _parseIntId(id);
      final res = await (intId == null
          ? _client
              .from(_table)
              .update(payload)
              .eq('id', id)
              .select()
              .maybeSingle()
          : _client
              .from(_table)
              .update(payload)
              .eq('id', intId)
              .select()
              .maybeSingle());

      if (res == null) throw Exception('Update returned no data');

      return CasoDisciplinario.fromJson(res);
    } catch (e, st) {
      developer.log('updateCaso exception: ${e.runtimeType} - $e',
          stackTrace: st);
      rethrow;
    }
  }

  Future<void> deleteCaso(String? id) async {
    if (id == null) throw Exception('deleteCaso requires id');

    try {
      final int? intId = _parseIntId(id);
      await (intId == null
          ? _client.from(_table).delete().eq('id', id)
          : _client.from(_table).delete().eq('id', intId));
    } catch (e, st) {
      developer.log('deleteCaso exception: ${e.runtimeType} - $e',
          stackTrace: st);
      rethrow;
    }
  }

  Future<void> softDeleteCaso(String numeroCaso) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null)
        throw Exception('Usuario no autenticado. No se puede eliminar.');

      final userId = user.id;
      final res = await _client
          .from(_table)
          .update({
            'eliminado': true,
            'fecha_eliminacion': DateTime.now().toUtc().toIso8601String(),
            'usuario_eliminacion': userId,
          })
          .eq('numero_caso', numeroCaso)
          .select()
          .maybeSingle();

      if (res == null) {
        developer.log(
            'softDeleteCaso: update returned no data. Revisa permisos/RLS.',
            name: 'SupabaseService.softDeleteCaso');
      } else {
        developer.log('softDeleteCaso completed for numero_caso=$numeroCaso',
            name: 'SupabaseService.softDeleteCaso');
      }
    } catch (e, st) {
      developer.log('softDeleteCaso exception: ${e.runtimeType} - $e',
          stackTrace: st);
      rethrow;
    }
  }

  Future<List<ProvinciaSummary>> getProvinceCaseSummary() async {
    try {
      final res = await _client.rpc('get_province_case_summary');
      final rows = _normalizeSelectResult(res);
      return rows.map((e) => ProvinciaSummary.fromJson(e)).toList();
    } catch (e, st) {
      developer.log('getProvinceCaseSummary exception: ${e.runtimeType} - $e',
          stackTrace: st);
      rethrow;
    }
  }

  // Dev helper: decodifica claims del JWT (usar solo en desarrollo)
  Map<String, dynamic>? decodeJwtClaims() {
    try {
      // Obtener token desde la sesión actual soportada por supabase_flutter v2
      final session = _client.auth.currentSession;
      final String? token = session?.accessToken;

      if (token == null || token.isEmpty) return null;

      final parts = token.split('.');
      if (parts.length != 3) return null;

      final payload = parts[1];
      final normalized = base64.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = json.decode(decoded);
      if (map is Map<String, dynamic>) return map;
      return null;
    } catch (e) {
      developer.log('decodeJwtClaims failed: $e');
      return null;
    }
  }

  int? _parseIntId(dynamic id) {
    if (id == null) return null;
    if (id is int) return id;
    if (id is String) return int.tryParse(id);
    return null;
  }
}
