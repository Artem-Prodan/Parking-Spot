import 'package:material_ui/material_ui.dart';

import '../models/user.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/session_storage.dart';
import 'login_screen.dart';
import 'parking_list_screen.dart';

class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key});

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late final ApiClient _apiClient;
  late final AuthService _authService;

  User? _user;
  bool _isLoading = true;
  bool _logoutPending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();

    _authService = AuthService(
      apiClient: _apiClient,
      storage: SessionStorage(),
    );

    _restoreSession();
  }

  @override
  void dispose() {
    _apiClient.close();

    super.dispose();
  }

  Future<void> _restoreSession() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = await _authService.restoreSession();

      if (!mounted) return;

      setState(() {
        _user = user;
      });
    } on ApiException catch (error) {
      if (!mounted) return;

      setState(() {
        _user = null;
        _errorMessage =
            '${error.message}\n'
            'Unable to verify your saved session.';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _user = null;
        _errorMessage = 'Unable to read or clear the saved session.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _onLogin(User user) {
    setState(() {
      _user = user;
      _errorMessage = null;
    });
  }

  Future<void> _logout() async {
    setState(() {
      _user = null;
      _isLoading = true;
      _errorMessage = null;
      _logoutPending = true;
    });

    try {
      await _authService.logout();

      if (!mounted) return;

      setState(() {
        _logoutPending = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Unable to clear the saved session. '
            'Please try signing out again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Parking Spot')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 16),

                Text(_errorMessage!, textAlign: TextAlign.center),

                const SizedBox(height: 24),

                FilledButton(
                  onPressed: _logoutPending ? _logout : _restoreSession,
                  child: const Text('Retry'),
                ),

                TextButton(onPressed: _logout, child: const Text('Sign out')),
              ],
            ),
          ),
        ),
      );
    }

    final user = _user;

    if (user == null) {
      return LoginScreen(authService: _authService, onLogin: _onLogin);
    }

    return ParkingListScreen(
      apiClient: _apiClient,
      user: user,
      onLogout: _logout,
    );
  }
}
