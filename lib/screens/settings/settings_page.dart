import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../main.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _parsePasswordError(dynamic e) {
    final errorStr = e.toString().toLowerCase();
    if (errorStr.contains('same_password') ||
        errorStr.contains('should be different')) {
      return 'New password must be different from the current password.';
    } else if (errorStr.contains('invalid login credentials') ||
        errorStr.contains('invalid_credentials') ||
        errorStr.contains('current password is incorrect')) {
      return 'Current password is incorrect. Please try again.';
    } else if (errorStr.contains('weak_password') ||
        errorStr.contains('password should be')) {
      return 'New password is too weak. Use at least 6 characters.';
    } else if (errorStr.contains('too many requests') ||
        errorStr.contains('rate')) {
      return 'Too many attempts. Please wait a moment and try again.';
    }
    return 'Error: ${e.toString()}';
  }

  void _showChangePasswordDialog() {
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    final outerContext = context;

    bool obscureCurrent = true;
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isLoading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            InputDecoration _fieldDecoration({
              required String label,
              required IconData prefixIconData,
              required bool obscure,
              required VoidCallback onToggle,
              String? helper,
            }) {
              return InputDecoration(
                labelText: label,
                helperText: helper,
                prefixIcon: Icon(
                  prefixIconData,
                  color: const Color(0xFF667eea),
                  size: 20,
                ),
                suffixIcon: IconButton(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      key: ValueKey(obscure),
                      color: Colors.grey[500],
                      size: 20,
                    ),
                  ),
                  onPressed: onToggle,
                  splashRadius: 18,
                ),
                filled: true,
                fillColor: const Color(0xFFF5F6FA),
                labelStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
                helperStyle: TextStyle(color: Colors.grey[500], fontSize: 11),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFF667eea),
                    width: 1.5,
                  ),
                ),
              );
            }

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              clipBehavior: Clip.antiAlias,
              elevation: 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 22,
                      horizontal: 24,
                    ),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.lock_reset_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Change Password',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Keep your account secure',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                    child: Column(
                      children: [
                        TextField(
                          controller: currentPasswordController,
                          obscureText: obscureCurrent,
                          style: const TextStyle(fontSize: 14),
                          decoration: _fieldDecoration(
                            label: 'Current Password',
                            prefixIconData: Icons.lock_outline_rounded,
                            obscure: obscureCurrent,
                            onToggle: () => setDialogState(
                              () => obscureCurrent = !obscureCurrent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: newPasswordController,
                          obscureText: obscureNew,
                          style: const TextStyle(fontSize: 14),
                          decoration: _fieldDecoration(
                            label: 'New Password',
                            prefixIconData: Icons.lock_person_outlined,
                            obscure: obscureNew,
                            onToggle: () =>
                                setDialogState(() => obscureNew = !obscureNew),
                            helper: 'Minimum 6 characters',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: confirmPasswordController,
                          obscureText: obscureConfirm,
                          style: const TextStyle(fontSize: 14),
                          decoration: _fieldDecoration(
                            label: 'Confirm New Password',
                            prefixIconData: Icons.lock_outlined,
                            obscure: obscureConfirm,
                            onToggle: () => setDialogState(
                              () => obscureConfirm = !obscureConfirm,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isLoading
                                ? null
                                : () => Navigator.of(dialogContext).pop(),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(color: Colors.grey.shade300),
                            ),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: isLoading
                                  ? null
                                  : const LinearGradient(
                                      colors: [
                                        Color(0xFF667eea),
                                        Color(0xFF764ba2),
                                      ],
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                    ),
                              borderRadius: BorderRadius.circular(12),
                              color: isLoading ? Colors.grey.shade300 : null,
                            ),
                            child: ElevatedButton(
                              onPressed: isLoading
                                  ? null
                                  : () async {
                                      final current = currentPasswordController
                                          .text
                                          .trim();
                                      final newPass = newPasswordController.text
                                          .trim();
                                      final confirm = confirmPasswordController
                                          .text
                                          .trim();

                                      if (current.isEmpty ||
                                          newPass.isEmpty ||
                                          confirm.isEmpty) {
                                        ScaffoldMessenger.of(
                                          outerContext,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Please fill in all fields.',
                                            ),
                                            backgroundColor: Colors.orange,
                                          ),
                                        );
                                        return;
                                      }
                                      if (newPass.length < 6) {
                                        ScaffoldMessenger.of(
                                          outerContext,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'New password must be at least 6 characters.',
                                            ),
                                            backgroundColor: Colors.orange,
                                          ),
                                        );
                                        return;
                                      }
                                      if (newPass != confirm) {
                                        ScaffoldMessenger.of(
                                          outerContext,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'New passwords do not match.',
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                        return;
                                      }

                                      setDialogState(() => isLoading = true);

                                      try {
                                        final supabase =
                                            Supabase.instance.client;
                                        final user = supabase.auth.currentUser;
                                        if (user == null ||
                                            user.email == null) {
                                          throw Exception(
                                            'User not logged in.',
                                          );
                                        }
                                        formSignInInProgress = true;
                                        AuthResponse signInResp;
                                        try {
                                          signInResp = await supabase.auth
                                              .signInWithPassword(
                                                email: user.email!,
                                                password: current,
                                              );
                                        } on AuthException catch (e) {
                                          formSignInInProgress = false;
                                          throw Exception(
                                            'Current password is incorrect. (${e.message})',
                                          );
                                        }
                                        if (signInResp.user == null) {
                                          formSignInInProgress = false;
                                          throw Exception(
                                            'Current password is incorrect.',
                                          );
                                        }
                                        try {
                                          final updateResp = await supabase.auth
                                              .updateUser(
                                                UserAttributes(
                                                  password: newPass,
                                                ),
                                              );
                                          if (updateResp.user == null) {
                                            throw Exception(
                                              'Password update failed.',
                                            );
                                          }
                                        } on AuthException catch (e) {
                                          throw Exception(e.message);
                                        } finally {
                                          formSignInInProgress = false;
                                        }
                                        if (dialogContext.mounted)
                                          Navigator.of(dialogContext).pop();
                                        if (outerContext.mounted) {
                                          ScaffoldMessenger.of(
                                            outerContext,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                '✅ Password changed successfully!',
                                              ),
                                              backgroundColor: Colors.green,
                                              duration: Duration(seconds: 3),
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        setDialogState(() => isLoading = false);
                                        if (outerContext.mounted) {
                                          ScaffoldMessenger.of(
                                            outerContext,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                _parsePasswordError(e),
                                              ),
                                              backgroundColor: Colors.red,
                                              duration: const Duration(
                                                seconds: 4,
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Change',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  bool _isDarkMode = false;

  static const _primaryGradient = LinearGradient(
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const _backgroundGradient = LinearGradient(
    colors: [Color(0xFFF8F9FC), Color(0xFFE8ECF5)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isDarkMode = prefs.getBool('isDark') ?? false;
    });
  }

  Future<void> _toggleTheme(bool value) async {
    setState(() {
      _isDarkMode = value;
    });
    myAppKey.currentState?.updateTheme(
      value ? ThemeMode.dark : ThemeMode.light,
    );
  }

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.transparent,
      body: Container(
        decoration: isDark
            ? const BoxDecoration(color: Colors.black)
            : const BoxDecoration(gradient: _backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  gradient: _primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF764ba2).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Settings',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Customize your experience',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.9),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.settings_rounded, color: Colors.white, size: 28),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      elevation: isDark ? 0 : 2,
                      color: isDark ? Colors.grey.shade900 : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: isDark
                            ? BorderSide(color: Colors.white.withOpacity(0.1))
                            : BorderSide.none,
                      ),
                      child: SwitchListTile(
                        title: const Text(
                          'Dark Mode',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          _isDarkMode ? 'Enabled' : 'Disabled',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        value: _isDarkMode,
                        onChanged: _toggleTheme,
                        activeThumbColor: const Color(0xFF667eea),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      elevation: isDark ? 0 : 2,
                      color: isDark ? Colors.grey.shade900 : Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: isDark
                            ? BorderSide(color: Colors.white.withOpacity(0.1))
                            : BorderSide.none,
                      ),
                      child: ListTile(
                        leading: const Icon(
                          Icons.lock_outline_rounded,
                          color: Color(0xFF667eea),
                        ),
                        title: const Text(
                          'Change Password',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        onTap: _showChangePasswordDialog,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
