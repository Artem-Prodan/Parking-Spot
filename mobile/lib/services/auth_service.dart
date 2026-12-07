import '../models/user.dart';
import 'api_client.dart';
import 'session_storage.dart';

class AuthService {
  final ApiClient apiClient;
  final SessionStorage storage;

  AuthService({required this.apiClient, required this.storage});

  // Create a new user account.
  Future<User> register({required String email, required String password}) {
    return apiClient.register(email: email, password: password);
  }

  // Authenticate and persist the access token.
  Future<User> login({required String email, required String password}) async {
    final response = await apiClient.login(email: email, password: password);

    await storage.saveToken(response.accessToken);

    apiClient.setAccessToken(response.accessToken);

    return response.user;
  }

  // Restore and validate an existing session.
  Future<User?> restoreSession() async {
    final token = await storage.readToken();

    if (token == null) {
      apiClient.setAccessToken(null);
      return null;
    }

    apiClient.setAccessToken(token);

    try {
      return await apiClient.getCurrentUser();
    } on ApiException catch (error) {
      if (error.type == ApiErrorType.unauthorized) {
        await logout();
        return null;
      }

      // Preserve the stored token if the server is unavailable.
      rethrow;
    }
  }

  // Remove the local session.
  Future<void> logout() async {
    apiClient.setAccessToken(null);
    await storage.clear();
  }
}
