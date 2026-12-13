import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../utils/token_manager.dart';

class ApiException implements Exception {
  final String message;
  final String? code;
  final int statusCode;
  final dynamic details;

  ApiException({
    required this.message,
    this.code,
    required this.statusCode,
    this.details,
  });

  @override
  String toString() => message;
}

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // Local Wi-Fi server (14 matches synced & live)
  static const String baseUrl = 'https://koora.intelakah.com/api/v1';
  static const String socketUrl = 'https://koora.intelakah.com';

  static String resolveUrl(String url) {
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    if (url.startsWith('/')) {
      return '$socketUrl$url';
    }
    return '$socketUrl/$url';
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await TokenManager.getToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<dynamic> _executeRequest(
    Future<http.Response> Function() requestFn,
  ) async {
    try {
      final response = await requestFn().timeout(const Duration(seconds: 25));
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException(
        message: 'No internet connection. Please check your network.',
        code: 'NETWORK_ERROR',
        statusCode: 0,
      );
    } on TimeoutException {
      throw ApiException(
        message: 'Connection timed out. Please try again.',
        code: 'TIMEOUT',
        statusCode: 408,
      );
    } on http.ClientException {
      throw ApiException(
        message: 'Unable to reach the server. Please check your connection.',
        code: 'CONNECTION_ERROR',
        statusCode: 0,
      );
    } catch (e) {
      final str = e.toString().replaceAll('Exception: ', '');
      throw ApiException(
        message: str.isNotEmpty ? str : 'An unexpected error occurred.',
        code: 'UNKNOWN_ERROR',
        statusCode: 500,
      );
    }
  }

  Future<dynamic> get(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _getHeaders();
    return _executeRequest(() => http.get(url, headers: headers));
  }

  Future<dynamic> post(String endpoint, Map<String, dynamic> data) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _getHeaders();
    return _executeRequest(
      () => http.post(url, headers: headers, body: jsonEncode(data)),
    );
  }

  Future<dynamic> put(String endpoint, Map<String, dynamic> data) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _getHeaders();
    return _executeRequest(
      () => http.put(url, headers: headers, body: jsonEncode(data)),
    );
  }

  Future<dynamic> delete(String endpoint) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final headers = await _getHeaders();
    return _executeRequest(() => http.delete(url, headers: headers));
  }

  Future<dynamic> uploadMultipart(
    String endpoint, {
    required String fieldName,
    String? filePath,
    List<int>? fileBytes,
    String? filename,
  }) async {
    final url = Uri.parse('$baseUrl$endpoint');
    final token = await TokenManager.getToken();
    final request = http.MultipartRequest('POST', url);

    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (filePath != null) {
      request.files.add(
        await http.MultipartFile.fromPath(
          fieldName,
          filePath,
          filename: filename,
        ),
      );
    } else if (fileBytes != null && filename != null) {
      request.files.add(
        http.MultipartFile.fromBytes(fieldName, fileBytes, filename: filename),
      );
    } else {
      throw ApiException(
        message: 'Either fileBytes or filePath must be provided',
        code: 'INVALID_INPUT',
        statusCode: 400,
      );
    }

    try {
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 120),
      );
      final response = await http.Response.fromStream(streamedResponse);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on SocketException {
      throw ApiException(
        message: 'No internet connection during upload.',
        code: 'NETWORK_ERROR',
        statusCode: 0,
      );
    } on TimeoutException {
      throw ApiException(
        message:
            'Upload timed out. Please try with a smaller file or faster network.',
        code: 'TIMEOUT',
        statusCode: 408,
      );
    } catch (e) {
      final str = e.toString().replaceAll('Exception: ', '');
      throw ApiException(
        message: 'Upload error: $str',
        code: 'UPLOAD_ERROR',
        statusCode: 500,
      );
    }
  }

  dynamic _handleResponse(http.Response response) {
    dynamic decoded;
    try {
      if (response.body.isNotEmpty) {
        decoded = jsonDecode(response.body);
      }
    } catch (_) {
      decoded = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded ?? {};
    }

    String message = 'Unknown error occurred';
    String? code;
    dynamic details;

    if (decoded is Map<String, dynamic>) {
      // 1. Check root message
      if (decoded['message'] is String &&
          (decoded['message'] as String).trim().isNotEmpty) {
        message = decoded['message'];
      }

      // 2. Check error field
      final errorField = decoded['error'];
      if (errorField is Map<String, dynamic>) {
        code = errorField['code']?.toString();
        details = errorField['details'];
        if (errorField['message'] is String &&
            (errorField['message'] as String).trim().isNotEmpty) {
          message = errorField['message'];
        }
      } else if (errorField is String && errorField.trim().isNotEmpty) {
        message = errorField;
      }
    } else if (response.body.isNotEmpty) {
      message = response.body;
    } else {
      message = _defaultMessageForStatus(response.statusCode);
    }

    throw ApiException(
      message: message,
      code: code,
      statusCode: response.statusCode,
      details: details,
    );
  }

  static String _defaultMessageForStatus(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Bad request. Please verify your data.';
      case 401:
        return 'Authentication required. Please login again.';
      case 403:
        return 'Access denied. You do not have permission.';
      case 404:
        return 'The requested resource was not found.';
      case 409:
        return 'Conflict with current server state.';
      case 500:
      default:
        return 'Server error occurred. Please try again.';
    }
  }
}
