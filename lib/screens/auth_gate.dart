import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'main_navigation_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({Key? key}) : super(key: key);
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        print('AuthGate: session = ${session != null ? "Active" : "null"}');

        if (session == null) {
          print('AuthGate: No session, showing LoginScreen');
          return const LoginScreen();
        }

        // User is authenticated, check for profile
        return FutureBuilder<Map<String, dynamic>?>(
          future: _fetchProfileWithRetry(),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Loading profile...'),
                    ],
                  ),
                ),
              );
            }

            if (profileSnapshot.hasError) {
              print('AuthGate: Profile error: ${profileSnapshot.error}');
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error, size: 48, color: Colors.red),
                      const SizedBox(height: 16),
                      Text('Error: ${profileSnapshot.error}'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () async {
                          await authService.signOut();
                        },
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (profileSnapshot.data == null) {
              print('AuthGate: Profile still not found');
              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_off, size: 48, color: Colors.orange),
                      const SizedBox(height: 16),
                      const Text('Profile not found'),
                      const Text('Please contact support'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () async {
                          await authService.signOut();
                        },
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                ),
              );
            }

            print('AuthGate: Profile loaded, role: ${profileSnapshot.data!['role']}');
            return const MainNavigationScreen();
          },
        );
      },
    );
  }

  // Fetch profile with retry logic
  Future<Map<String, dynamic>?> _fetchProfileWithRetry() async {
    // Try fetching profile up to 3 times with delays
    for (int i = 0; i < 3; i++) {
      final profile = await authService.fetchProfile();
      if (profile != null) {
        return profile;
      }

      if (i < 2) {
        print('AuthGate: Profile not found, retry ${i + 1}/2');
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }

    return null;
  }
}