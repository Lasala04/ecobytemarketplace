import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String role,
    required String fullName,
    DateTime? birthday,
  }) async {
    final response = await _supabase.auth.signUp(
      email: email,
      password: password,
    );

    if (response.user != null) {
      final profileData = {
        'id': response.user!.id,
        'email': email,
        'role': role,
        'full_name': fullName,
        'created_at': DateTime.now().toIso8601String(),
      };
      if (birthday != null) {
        profileData['birthday'] = birthday.toIso8601String();
      }
      await _supabase.from('profiles').insert(profileData);
    }
    return response;
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  User? get currentUser => _supabase.auth.currentUser;

  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  Future<Map<String, dynamic>?> fetchProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    final response = await _supabase
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    // Updated handling: check for null instead of .error/.data
    if (response == null) {
      print('fetchProfile error: No profile found');
      return null;
    }
    return response as Map<String, dynamic>;
  }

  Future<void> updateProfile({
    required String email,
    required String role,
    required String bio,
    required String photoUrl,
    String? fullName,
    DateTime? birthday,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final updates = {
      'email': email,
      'role': role,
      'bio': bio,
      'photo_url': photoUrl,
      if (fullName != null) 'full_name': fullName,
      if (birthday != null) 'birthday': birthday.toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    };

    // Updated handling: just execute, catch exception on error
    await _supabase
        .from('profiles')
        .update(updates)
        .eq('id', user.id);
  }
}
