import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/app_user.dart';

class UserService {
  final _supabase = Supabase.instance.client;

  Future<AppUser?> getUserProfileByEmail(String email) async {
    try {
      final data = await _supabase
          .from('app_users')
          .select()
          .eq('email', email.toLowerCase().trim())
          .maybeSingle();

      if (data == null) return null;
      return AppUser.fromJson(data);
    } catch (e) {
      print('ERROR fetching user profile for email $email: $e');
      return null;
    }
  }

  Future<AppUser?> getUserProfile(String userId) async {
    try {
      final data = await _supabase
          .from('app_users')
          .select()
          .eq('id', userId)
          .maybeSingle();

      if (data == null) {
        return null;
      }

      final user = AppUser.fromJson(data);

      final authUser = _supabase.auth.currentUser;
      if (authUser != null && authUser.id == userId) {
        final meta = authUser.userMetadata;
        if (meta != null) {
          final metaRole = meta['role'] as String?;
          if (metaRole != null) {
            return user.copyWith(
              role: metaRole,
              name: user.name ?? meta['name'] as String?,
            );
          }
        }
      }

      return user;
    } catch (e) {
      print('ERROR fetching user profile for $userId: $e');
      return null;
    }
  }

  Future<String?> updateUserProfile(AppUser user) async {
    try {
      print(
        'DEBUG: Attempting to upsert profile for ${user.id} with email ${user.email}',
      );
      await _supabase.from('app_users').upsert({
        'id': user.id,
        'email': user.email,
        'name': user.name,
        'full_name': user.fullName,
        'bio': user.bio,
        'role': user.role,
        'student_id': user.studentId,
        'avatar_url': user.avatarUrl,
      });
      print('DEBUG: Profile upsert successful');
      return null;
    } catch (e) {
      print('ERROR: Profile update failed: $e');
      return e.toString();
    }
  }

  Future<String?> uploadAvatar(
    String userId,
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      final path = '$userId/avatar.jpg';

      await _supabase.storage
          .from('profiles')
          .uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(upsert: true),
          );

      final publicUrl = _supabase.storage.from('profiles').getPublicUrl(path);
      return publicUrl;
    } catch (e) {
      print('Error uploading avatar: $e');
      return null;
    }
  }
}
