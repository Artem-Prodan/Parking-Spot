// This file handles communication with the backend API.
// It provides methods for user authentication, parking search,
// temporary reservations, and error handling.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/hold_response.dart';
import '../models/parking_search_response.dart';
import '../models/user.dart';
import '../models/auth_response.dart';

enum ApiErrorType {
  network,
  timeout,
  validation,
  conflict,
  server,
  invalidResponse,
  unauthorized,
  forbidden,
}

class ApiException implements Exception {
  final ApiErrorType type;
  final String message;
  final int? statusCode;

  const ApiException(this.type, this.message, {this.statusCode});

  // A failed response does not always mean the write was rejected.
  bool get outcomeUnknown =>
      type == ApiErrorType.network ||
      type == ApiErrorType.timeout ||
      type == ApiErrorType.server ||
      type == ApiErrorType.invalidResponse;

  @override
  String toString() => message;
}

class ApiClient {
  final http.Client _client;
  String? _accessToken;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  // Set or remove the current access token.
  void setAccessToken(String? token) {
    _accessToken = token;
  }

  // Prepare request headers and include authentication when required.
  Map<String, String> _headers({bool authenticated = true}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (authenticated && _accessToken != null)
        'Authorization': 'Bearer $_accessToken',
    };
  }

  // Register a new user account.
  Future<User> register({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/register');

    return _execute(
      request: () => _client.post(
        uri,
        headers: _headers(authenticated: false),
        body: jsonEncode({'email': email, 'password': password}),
      ),
      expectedStatus: 201,
      parser: User.fromJson,
    );
  }

  // Authenticate a user.
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/login');

    return _execute(
      request: () => _client.post(
        uri,
        headers: _headers(authenticated: false),
        body: jsonEncode({'email': email, 'password': password}),
      ),
      expectedStatus: 200,
      parser: AuthResponse.fromJson,
    );
  }

  // Retrieve the authenticated user's profile.
  Future<User> getCurrentUser() async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/auth/me');

    return _execute(
      request: () => _client.get(uri, headers: _headers()),
      expectedStatus: 200,
      parser: User.fromJson,
    );
  }

  // Retrieve parking spaces from the web service.
  Future<ParkingSearchResponse> getParkingSpaces({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/parking/spaces').replace(
      queryParameters: {
        'latitude': latitude.toString(),
        'longitude': longitude.toString(),
      },
    );

    return _execute(
      request: () => _client.get(uri, headers: _headers()),
      expectedStatus: 200,
      parser: ParkingSearchResponse.fromJson,
    );
  }

  // Request a temporary parking hold.
  Future<HoldResponse> createHold({
    required String spaceId,
    required String operationId,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/reservations/hold');

    return _execute(
      request: () => _client.post(
        uri,
        headers: {..._headers(), 'Idempotency-Key': operationId},
        body: jsonEncode({'space_id': spaceId}),
      ),
      expectedStatus: 201,
      parser: HoldResponse.fromJson,
    );
  }

  // Execute a request and interpret its result.
  Future<T> _execute<T>({
    required Future<http.Response> Function() request,
    required int expectedStatus,
    required T Function(Map<String, dynamic>) parser,
  }) async {
    try {
      final response = await request().timeout(ApiConfig.timeout);

      if (response.statusCode != expectedStatus) {
        throw _handleError(response);
      }

      final data =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;

      return parser(data);
    } on TimeoutException {
      throw const ApiException(ApiErrorType.timeout, 'The request timed out.');
    } on SocketException {
      throw const ApiException(
        ApiErrorType.network,
        'Unable to connect to the server.',
      );
    } on http.ClientException {
      throw const ApiException(
        ApiErrorType.network,
        'Unable to connect to the server.',
      );
    } on FormatException {
      throw const ApiException(
        ApiErrorType.invalidResponse,
        'The server returned an invalid response.',
      );
    } on TypeError {
      throw const ApiException(
        ApiErrorType.invalidResponse,
        'The server returned unexpected data.',
      );
    }
  }

  // Convert HTTP errors into application-specific exceptions.
  ApiException _handleError(http.Response response) {
    final statusCode = response.statusCode;
    String? detail;

    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));

      if (data is Map && data['detail'] is String) {
        detail = data['detail'] as String;
      }
    } on FormatException {
      // Use the default error message.
    }

    if (statusCode == 401) {
      return ApiException(
        ApiErrorType.unauthorized,
        detail ?? 'Authentication required.',
        statusCode: statusCode,
      );
    }

    if (statusCode == 403) {
      return ApiException(
        ApiErrorType.forbidden,
        detail ?? 'Access denied.',
        statusCode: statusCode,
      );
    }

    if (statusCode == 409) {
      return ApiException(
        ApiErrorType.conflict,
        detail ?? 'The operation conflicts with the current state.',
        statusCode: statusCode,
      );
    }

    if (statusCode >= 400 && statusCode < 500) {
      return ApiException(
        ApiErrorType.validation,
        detail ?? 'The request was rejected.',
        statusCode: statusCode,
      );
    }

    return ApiException(
      ApiErrorType.server,
      detail ?? 'The service is temporarily unavailable.',
      statusCode: statusCode,
    );
  }

  // Release HTTP client resources.
  void close() {
    _client.close();
  }
}
