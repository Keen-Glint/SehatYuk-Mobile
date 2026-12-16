import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

typedef UnauthorizedCallback = Future<void> Function();

class ApiClient {
  ApiClient({
    required this._tokenStorage,
    http.Client? httpClient,
    this._baseUrl,
    this.onUnauthorized,
  }) : _httpClient = httpClient ?? http.Client();

  final TokenStorage _tokenStorage;
  final http.Client _httpClient;
  final String? _baseUrl;
  final UnauthorizedCallback? onUnauthorized;

  static const Duration _timeout = Duration(seconds: 15);

  String get baseUrl => _baseUrl ?? AppConfig.apiBaseUrl;

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParameters,
    bool requiresAuth = false,
  }) {
    return _request(
      method: 'GET',
      path: path,
      queryParameters: queryParameters,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, Object?>? body,
    bool requiresAuth = false,
  }) {
    return _request(
      method: 'POST',
      path: path,
      body: body,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, Object?>? body,
    bool requiresAuth = false,
  }) {
    return _request(
      method: 'PUT',
      path: path,
      body: body,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    bool requiresAuth = false,
  }) {
    return _request(
      method: 'DELETE',
      path: path,
      requiresAuth: requiresAuth,
    );
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String fileField,
    required List<int> fileBytes,
    required String filename,
    Map<String, String> fields = const <String, String>{},
    bool requiresAuth = true,
    Duration timeout = const Duration(seconds: 45),
  }) async {
    final String normalizedPath = path.startsWith('/') ? path : '/$path';
    final Uri uri = Uri.parse('$baseUrl$normalizedPath');

    final String? token = await _tokenStorage.readToken();
    final http.MultipartRequest request = http.MultipartRequest('POST', uri)
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes(
          fileField,
          fileBytes,
          filename: filename,
        ),
      );

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    http.Response response;
    try {
      final http.StreamedResponse streamed =
          await _httpClient.send(request).timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        message:
            'Analisis foto melebihi batas waktu. Periksa koneksi internet lalu coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        message:
            'Tidak dapat terhubung ke server SehatYuk. Pastikan backend aktif dan koneksi stabil.',
      );
    } on http.ClientException {
      throw const ApiException(
        message:
            'Terjadi gangguan saat mengunggah foto ke server SehatYuk. Silakan coba lagi.',
      );
    }

    final Map<String, dynamic> payload = _decodeJsonMap(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return payload;
    }

    if (response.statusCode == 401 && requiresAuth && onUnauthorized != null) {
      await onUnauthorized!();
    }

    final String message = _extractErrorMessage(response.statusCode, payload);
    final Map<String, List<String>> fieldErrors = _extractFieldErrors(payload);

    throw ApiException(
      message: message,
      statusCode: response.statusCode,
      fieldErrors: fieldErrors,
    );
  }

  Future<Map<String, dynamic>> _request({
    required String method,
    required String path,
    Map<String, String>? queryParameters,
    Map<String, Object?>? body,
    required bool requiresAuth,
  }) async {
    final String normalizedPath = path.startsWith('/') ? path : '/$path';
    final Uri uri = Uri.parse('$baseUrl$normalizedPath').replace(
      queryParameters: (queryParameters == null || queryParameters.isEmpty)
          ? null
          : queryParameters,
    );

    final String? token = await _tokenStorage.readToken();
    final Map<String, String> headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    http.Response response;
    try {
      switch (method) {
        case 'GET':
          response = await _httpClient.get(uri, headers: headers).timeout(_timeout);
        case 'POST':
          response = await _httpClient
              .post(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(_timeout);
        case 'PUT':
          response = await _httpClient
              .put(
                uri,
                headers: headers,
                body: body == null ? null : jsonEncode(body),
              )
              .timeout(_timeout);
        case 'DELETE':
          response = await _httpClient.delete(uri, headers: headers).timeout(_timeout);
        default:
          throw ApiException(message: 'Metode HTTP tidak didukung: $method');
      }
    } on TimeoutException {
      throw const ApiException(
        message: 'Koneksi ke server melebihi batas waktu. Periksa jaringan lalu coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        message: 'Tidak dapat terhubung ke server SehatYuk. Pastikan backend aktif dan koneksi stabil.',
      );
    } on http.ClientException {
      throw const ApiException(
        message: 'Terjadi gangguan saat menghubungi server SehatYuk. Silakan coba lagi.',
      );
    }

    final Map<String, dynamic> payload = _decodeJsonMap(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return payload;
    }

    if (response.statusCode == 401 && requiresAuth && onUnauthorized != null) {
      await onUnauthorized!();
    }

    final String message = _extractErrorMessage(response.statusCode, payload);
    final Map<String, List<String>> fieldErrors = _extractFieldErrors(payload);

    throw ApiException(
      message: message,
      statusCode: response.statusCode,
      fieldErrors: fieldErrors,
    );
  }

  Map<String, dynamic> _decodeJsonMap(String rawBody) {
    if (rawBody.trim().isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final Object? decoded = jsonDecode(rawBody);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return <String, dynamic>{'data': decoded};
    } on FormatException {
      return <String, dynamic>{};
    }
  }

  String _extractErrorMessage(int statusCode, Map<String, dynamic> payload) {
    final Object? rawMessage = payload['message'];
    if (rawMessage is String && rawMessage.trim().isNotEmpty) {
      return rawMessage.trim();
    }

    if (statusCode == 401) {
      return 'Sesi masuk tidak valid atau sudah berakhir. Silakan masuk kembali.';
    }
    if (statusCode == 403) {
      return 'Akun Anda tidak memiliki izin untuk mengakses fitur ini.';
    }
    if (statusCode == 422) {
      return 'Data yang dimasukkan belum valid. Periksa kembali isian formulir.';
    }
    return 'Permintaan gagal dengan status $statusCode. Silakan coba lagi.';
  }

  Map<String, List<String>> _extractFieldErrors(Map<String, dynamic> payload) {
    final Object? rawErrors = payload['errors'];
    if (rawErrors is! Map<String, dynamic>) {
      return const <String, List<String>>{};
    }

    final Map<String, List<String>> result = <String, List<String>>{};
    for (final MapEntry<String, dynamic> entry in rawErrors.entries) {
      final Object? value = entry.value;
      if (value is List<dynamic>) {
        final List<String> messages = value
            .whereType<String>()
            .map((String item) => item.trim())
            .where((String item) => item.isNotEmpty)
            .toList(growable: false);
        if (messages.isNotEmpty) {
          result[entry.key] = messages;
        }
      } else if (value is String && value.trim().isNotEmpty) {
        result[entry.key] = <String>[value.trim()];
      }
    }
    return result;
  }
}
