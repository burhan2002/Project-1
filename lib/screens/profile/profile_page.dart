import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/app_user.dart';
import '../../services/user_service.dart';

class ProfilePage extends StatefulWidget {
  final String? userId;
  final String? userEmail;
  const ProfilePage({super.key, this.userId, this.userEmail});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _userService = UserService();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _fullNameController;
  late TextEditingController _bioController;
  late TextEditingController _studentIdController;

  AppUser? _user;
  bool _isLoading = true;
  bool _isSaving = false;

  bool get _isViewMode {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (widget.userId != null && widget.userId != currentUserId) return true;
    if (widget.userEmail != null &&
        widget.userEmail != Supabase.instance.client.auth.currentUser?.email)
      return true;
    return false;
  }

  static const _primaryGradient = LinearGradient(
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _fullNameController = TextEditingController();
    _bioController = TextEditingController();
    _studentIdController = TextEditingController();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    String? idToLoad = widget.userId;

    if (idToLoad == null && widget.userEmail != null) {
      final user = await _userService.getUserProfileByEmail(widget.userEmail!);
      idToLoad = user?.id;
    }

    idToLoad ??= Supabase.instance.client.auth.currentUser?.id;

    if (idToLoad == null) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      final user = await _userService.getUserProfile(idToLoad);
      if (mounted) {
        setState(() {
          _user = user;
          if (user != null) {
            _nameController.text = user.name ?? '';
            _fullNameController.text = user.fullName ?? '';
            _bioController.text = user.bio ?? '';
            _studentIdController.text = user.studentId ?? '';
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      print('ERROR: Failed to load profile: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showSnackBar('Failed to load profile: $e', isError: true);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _fullNameController.dispose();
    _bioController.dispose();
    _studentIdController.dispose();
    super.dispose();
  }

  Future<void> _pickAndUploadImage() async {
    if (_isViewMode) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      Uint8List? bytes = file.bytes;

      if (bytes == null && file.path != null && !kIsWeb) {
        bytes = File(file.path!).readAsBytesSync();
      }

      if (bytes != null && _user != null) {
        setState(() => _isSaving = true);
        try {
          final url = await _userService.uploadAvatar(
            _user!.id,
            bytes,
            file.name,
          );
          if (url != null) {
            final updatedUser = _user!.copyWith(avatarUrl: url);
            await _userService.updateUserProfile(updatedUser);
            setState(() => _user = updatedUser);
            _showSnackBar('Avatar updated successfully!');
          } else {
            _showSnackBar(
              'Failed to upload avatar. Please check your storage settings.',
              isError: true,
            );
          }
        } catch (e) {
          _showSnackBar('Error: $e', isError: true);
        } finally {
          if (mounted) setState(() => _isSaving = false);
        }
      } else {
        _showSnackBar('Could not read the selected file.', isError: true);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (_isViewMode) return;
    if (!_formKey.currentState!.validate()) return;

    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) {
      _showSnackBar(
        'User session not found. Please log in again.',
        isError: true,
      );
      return;
    }

    setState(() => _isSaving = true);

    final authMetadata =
        Supabase.instance.client.auth.currentUser?.userMetadata;
    final updatedUser =
        (_user ??
                AppUser(
                  id: currentUserId,
                  email: Supabase.instance.client.auth.currentUser?.email ?? '',
                  createdAt: DateTime.now(),
                  role: authMetadata?['role'] as String?,
                ))
            .copyWith(
              name: _nameController.text.trim(),
              fullName: _fullNameController.text.trim(),
              bio: _bioController.text.trim(),
              studentId: _studentIdController.text.trim(),
              role: _user?.role ?? authMetadata?['role'] as String?,
            );

    final error = await _userService.updateUserProfile(updatedUser);
    if (mounted) {
      setState(() {
        _isSaving = false;
        if (error == null) {
          _user = updatedUser;
          _showSnackBar('Profile updated successfully!');
        } else {
          _showSnackBar('Failed: $error', isError: true);
        }
      });
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade400 : Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : const Color(0xFFF8F9FC),
      appBar: _buildAppBar(isDark),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      _buildAvatarSection(isDark),
                      const SizedBox(height: 32),
                      _buildInfoCard(isDark),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
      bottomNavigationBar: (_isLoading || _isViewMode)
          ? null
          : Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SafeArea(child: _buildSaveButton()),
            ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isDark) {
    String title = 'My Profile';
    if (_isViewMode) {
      if (_isLoading) {
        title = 'User Profile';
      } else {
        final currentRole = _user?.role ?? 'student';
        final isFaculty = currentRole == 'faculty' || currentRole == 'teacher';
        title = isFaculty ? 'Faculty Profile' : 'Student Profile';
      }
    }

    return AppBar(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      centerTitle: true,
      elevation: 0,
      backgroundColor: isDark ? Colors.black : Colors.white,
      foregroundColor: isDark ? Colors.white : Colors.black87,
    );
  }

  Widget _buildAvatarSection(bool isDark) {
    final authRole =
        Supabase.instance.client.auth.currentUser?.userMetadata?['role'];
    final currentRole = _user?.role ?? authRole ?? 'student';
    final isFaculty = currentRole == 'faculty' || currentRole == 'teacher';

    return Column(
      children: [
        Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                gradient: _primaryGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: CircleAvatar(
                radius: 60,
                backgroundColor: isDark ? Colors.grey.shade900 : Colors.white,
                backgroundImage: _user?.avatarUrl != null
                    ? NetworkImage(_user!.avatarUrl!)
                    : null,
                child: _user?.avatarUrl == null
                    ? Icon(
                        Icons.person_rounded,
                        size: 60,
                        color: Colors.grey.shade400,
                      )
                    : null,
              ),
            ),
            if (!_isViewMode)
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: _isSaving ? null : _pickAndUploadImage,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: _primaryGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          _user?.email ?? '',
          style: TextStyle(
            color: isDark ? Colors.white70 : Colors.grey.shade600,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: (isFaculty ? Colors.orange : Colors.blue).withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: (isFaculty ? Colors.orange : Colors.blue).withOpacity(0.3),
            ),
          ),
          child: Text(
            (isFaculty ? 'FACULTY' : 'STUDENT'),
            style: TextStyle(
              color: isFaculty ? Colors.orange.shade700 : Colors.blue.shade700,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard(bool isDark) {
    final authRole =
        Supabase.instance.client.auth.currentUser?.userMetadata?['role'];
    final currentRole = _user?.role ?? authRole ?? 'student';
    final isFaculty = currentRole == 'faculty' || currentRole == 'teacher';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 20,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(
            controller: _nameController,
            label: 'Display Name',
            hint: 'How people see you',
            icon: Icons.person_outline_rounded,
            isDark: isDark,
          ),
          const SizedBox(height: 20),
          _buildTextField(
            controller: _fullNameController,
            label: 'Full Name',
            hint: 'Your legal name',
            icon: Icons.badge_outlined,
            isDark: isDark,
          ),
          const SizedBox(height: 20),
          if (!isFaculty) ...[
            _buildTextField(
              controller: _studentIdController,
              label: 'Student ID',
              hint: 'Enter your ID',
              icon: Icons.numbers_rounded,
              isDark: isDark,
            ),
            const SizedBox(height: 20),
          ],
          _buildTextField(
            controller: _bioController,
            label: 'Bio',
            hint: 'Tell us about yourself',
            icon: Icons.info_outline_rounded,
            isDark: isDark,
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required bool isDark,
    int maxLines = 1,
    String? Function(String?)? validator,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white70 : Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          readOnly: _isViewMode,
          textInputAction: textInputAction,
          validator:
              validator ??
              (value) {
                if (label != 'Bio' && (value == null || value.trim().isEmpty)) {
                  return '$label is required';
                }
                return null;
              },
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: isDark ? Colors.white24 : Colors.grey.shade400,
            ),
            prefixIcon: Icon(icon, color: const Color(0xFF667eea), size: 20),
            filled: true,
            fillColor: isDark
                ? Colors.white.withOpacity(0.05)
                : Colors.grey.shade50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            errorStyle: const TextStyle(height: 0.8),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveProfile,
        style: ElevatedButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: _primaryGradient,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            alignment: Alignment.center,
            child: _isSaving
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    'Save Changes',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
