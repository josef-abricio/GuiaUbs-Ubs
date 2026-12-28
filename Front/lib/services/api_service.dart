import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'ubs_session.dart';

class ApiService {
  static const String _envUrl = String.fromEnvironment('API_URL');
  static const String _envPublicUrl = String.fromEnvironment('PUBLIC_SITE_URL');

  static String get baseUrl {
    if (_envUrl.isNotEmpty) return _envUrl;
    if (kReleaseMode) {
      return 'https://guiaubs-site.onrender.com/api';
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  static String get publicSiteUrl {
    if (_envPublicUrl.isNotEmpty) {
      return _envPublicUrl.replaceAll(RegExp(r'/+$'), '');
    }
    final base = baseUrl.replaceAll(RegExp(r'/+$'), '');
    if (base.endsWith('/api')) {
      return base.substring(0, base.length - 4);
    }
    return base;
  }

  static Uri _uri(String path, [Map<String, String>? query]) {
    return Uri.parse(
      '$baseUrl$path',
    ).replace(queryParameters: (query == null || query.isEmpty) ? null : query);
  }

  static dynamic _decodeResponse(http.Response res) {
    if (res.statusCode == 204 || res.body.isEmpty) return null;
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }
    final msg = (data is Map && data['erro'] != null)
        ? data['erro'].toString()
        : 'Erro HTTP ${res.statusCode}';
    throw Exception(msg);
  }

  // ---------------------------------------------------------------------------
  // AUTENTICAÇÃO / SAÚDE DO SERVIDOR
  // ---------------------------------------------------------------------------
  static Future<bool> checkHealth() async {
    try {
      final res = await http
          .get(_uri('/health'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return false;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      return data is Map && data['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>> login({
    required String email,
    required String senha,
  }) async {
    final res = await http
        .post(
          _uri('/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'email': email, 'senha': senha}),
        )
        .timeout(const Duration(seconds: 30));
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  // ---------------------------------------------------------------------------
  // UBS / PERFIL / ADMIN
  // ---------------------------------------------------------------------------
  static Future<Map<String, dynamic>> getAdminResumo() async {
    final res = await http.get(_uri('/ubs/resumo'));
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<List<Map<String, dynamic>>> getAllUbs() async {
    final res = await http.get(_uri('/ubs'));
    final list = _decodeResponse(res) as List<dynamic>;
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<Map<String, dynamic>> createUbs(
    Map<String, dynamic> data,
  ) async {
    final res = await http.post(
      _uri('/ubs'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<void> updateUbsPassword(int id, String novaSenha) async {
    final res = await http.patch(
      _uri('/ubs/$id/senha'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'senha': novaSenha}),
    );
    _decodeResponse(res);
  }

  static Future<void> deleteUbs(int id) async {
    final res = await http.delete(_uri('/ubs/$id'));
    _decodeResponse(res);
  }

  static Future<Map<String, dynamic>> getUbs([int? id]) async {
    final ubsId = id ?? UbsSession.ubsId;
    final res = await http.get(_uri('/ubs/$ubsId'));
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<Map<String, dynamic>> getUbsByCodigo(String codigo) async {
    final res = await http.get(
      _uri('/ubs/codigo/${Uri.encodeComponent(codigo.trim())}'),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<Map<String, dynamic>> updateUbs(
    int id,
    Map<String, dynamic> data,
  ) async {
    final res = await http.put(
      _uri('/ubs/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  // ---------------------------------------------------------------------------
  // AGENDA / ESPECIALIDADES / ATENDIMENTOS
  // ---------------------------------------------------------------------------
  static Future<List<Map<String, dynamic>>> getEspecialidades() async {
    final res = await http.get(_uri('/especialidades'));
    final list = _decodeResponse(res) as List<dynamic>;
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<List<Map<String, dynamic>>> getAtendimentos({
    int? ubsId,
    String? q,
  }) async {
    final id = ubsId ?? UbsSession.ubsId;
    final query = <String, String>{'ubs_id': '$id'};
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/atendimentos', query));
    final list = _decodeResponse(res) as List<dynamic>;
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<Map<String, dynamic>> saveAtendimento(
    Map<String, dynamic> data,
  ) async {
    final res = await http.post(
      _uri('/atendimentos'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<void> deleteAtendimento(int id) async {
    final res = await http.delete(_uri('/atendimentos/$id'));
    _decodeResponse(res);
  }

  // ---------------------------------------------------------------------------
  // MEDICAMENTOS
  // ---------------------------------------------------------------------------
  static Future<List<Map<String, dynamic>>> getMedicamentos({
    int? ubsId,
    String? q,
  }) async {
    final id = ubsId ?? UbsSession.ubsId;
    final query = <String, String>{'ubs_id': '$id'};
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/medicamentos', query));
    final list = _decodeResponse(res) as List<dynamic>;
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<Map<String, dynamic>> createMedicamento(
    Map<String, dynamic> data,
  ) async {
    final res = await http.post(
      _uri('/medicamentos'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  // ---------------------------------------------------------------------------
  // VACINAS
  // ---------------------------------------------------------------------------
  static Future<List<Map<String, dynamic>>> getVacinas({
    int? ubsId,
    String? q,
  }) async {
    final id = ubsId ?? UbsSession.ubsId;
    final query = <String, String>{'ubs_id': '$id'};
    if (q != null && q.trim().isNotEmpty) query['q'] = q.trim();
    final res = await http.get(_uri('/vacinas', query));
    final list = _decodeResponse(res) as List<dynamic>;
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<Map<String, dynamic>> createVacina(
    Map<String, dynamic> data,
  ) async {
    final res = await http.post(
      _uri('/vacinas'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<Map<String, dynamic>> updateVacina(
    int id,
    Map<String, dynamic> data,
  ) async {
    final res = await http.put(
      _uri('/vacinas/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<void> deleteVacina(int id) async {
    final res = await http.delete(_uri('/vacinas/$id'));
    _decodeResponse(res);
  }

  // ---------------------------------------------------------------------------
  // CAMPANHAS
  // ---------------------------------------------------------------------------
  static Future<List<Map<String, dynamic>>> getCampanhas({int? ubsId}) async {
    final id = ubsId ?? UbsSession.ubsId;
    final res = await http.get(_uri('/campanhas', {'ubs_id': '$id'}));
    final list = _decodeResponse(res) as List<dynamic>;
    return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<Map<String, dynamic>> createCampanha(
    Map<String, dynamic> data,
  ) async {
    final res = await http.post(
      _uri('/campanhas'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<Map<String, dynamic>> updateCampanha(
    int id,
    Map<String, dynamic> data,
  ) async {
    final res = await http.put(
      _uri('/campanhas/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(data),
    );
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<Map<String, dynamic>> publicarCampanha(int id) async {
    final res = await http.patch(_uri('/campanhas/$id/publicar'));
    return Map<String, dynamic>.from(_decodeResponse(res) as Map);
  }

  static Future<void> deleteCampanha(int id) async {
    final res = await http.delete(_uri('/campanhas/$id'));
    _decodeResponse(res);
  }
}
