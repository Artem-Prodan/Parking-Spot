// This file handles communication with the backend API.
// It provides methods to search for available parking spaces
// create temporary parking reservations and handling errors.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/hold_response.dart';
import '../models/parking_search_response.dart';

enum ApiErrorType {
  network,
  timeout,
  validation,
  conflict,
  server,
  invalidResponse,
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

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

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
      request: () => _client.get(uri),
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
        headers: {
          'Content-Type': 'application/json',
          'Idempotency-Key': operationId,
        },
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

  void close() {
    _client.close();
  }
}
