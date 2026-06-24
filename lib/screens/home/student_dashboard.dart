import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/classroom.dart';
import '../../models/homework.dart';
import '../../services/class_service.dart';
import '../../services/homework_service.dart';
import '../../services/notification_service.dart';
import '../../services/submission_service.dart';
import '../login/login_page.dart';
import '../settings/settings_page.dart';
import '../topics/c_topics_page.dart';
import '../topics/topics_page.dart';
import 'student_classroom_page.dart';
import '../live_session_page.dart';
import '../notifications/notifications_page.dart';
import '../student/ai_helper_screen.dart';
import '../../services/app_notification_service.dart';
import '../../services/user_service.dart';
import '../../models/app_user.dart';
import '../profile/profile_page.dart';

class NextPage extends StatefulWidget {
  const NextPage({super.key, required this.userEmail, required this.userId});
  final String userEmail;
  final String userId;

  @override
  State<NextPage> createState() => _NextPageState();
}

class _NextPageState extends State<NextPage>
    with SingleTickerProviderStateMixin {
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  RealtimeChannel? _classroomChannel;
  final _classService = ClassService();
  final _hwService = HomeworkService();
  final _appNotifService = AppNotificationService();
  final _userService = UserService();
  AppUser? _userProfile;
  List<Homework> _homeworks = [];
  List<Classroom> _classrooms = [];
  bool _hasNewReply = false;
  Set<String> _newReplyClassIds = {};
  final Set<String> _expandedClasses = {};
  bool _isLoading = true;
  int _unreadCount = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  int _currentTabIndex = 0;

  static const _primaryGradient = LinearGradient(
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const _secondaryGradient = LinearGradient(
    colors: [Color(0xFF11998e), Color(0xFF38ef7d)],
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
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );
    _animationController.forward();
    _loadHomeworks();
    _loadUnread();
    _loadUserProfile();
    NotificationService().addListener(_onHomeworkNotification);
    NotificationService().addListener(_onReplyNotification);

    Supabase.instance.client
        .channel('public:notices')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notices',
          callback: (payload) {
            if (mounted) _loadHomeworks();
          },
        )
        .subscribe();

    Supabase.instance.client
        .channel('public:materials')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'materials',
          callback: (payload) {
            if (mounted) _loadHomeworks();
          },
        )
        .subscribe();

    Supabase.instance.client
        .channel('public:submissions')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'submissions',
          callback: (payload) {
            if (mounted) _loadHomeworks();
          },
        )
        .subscribe();

    _classroomChannel = Supabase.instance.client
        .channel('public:classrooms')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'classrooms',
          callback: (payload) {
            if (mounted) _loadHomeworks();
          },
        )
        .subscribe();

    Supabase.instance.client
        .channel('public:questions')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'questions',
          callback: (payload) {
            final updatedQuestion = payload.newRecord;
            if (updatedQuestion['replies'] != null) {
              final replies = updatedQuestion['replies'] as List<dynamic>;
              if (replies.isNotEmpty) {
                final lastReply = replies.last;

                if (lastReply['authoremail'] != null &&
                    lastReply['authoremail'] != widget.userEmail) {
                  setState(() {
                    _hasNewReply = true;
                    _newReplyClassIds.add(updatedQuestion['classid'] as String);
                  });
                  NotificationService().notify();
                }
              }
            }
          },
        )
        .subscribe();

    Supabase.instance.client
        .channel('public:live_sessions')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'live_sessions',
          callback: (payload) {
            final newSession = payload.newRecord;
            final classroomId = newSession['classroom_id'] as String?;
            final sessionId = newSession['id'] as String?;
            final roomName = newSession['room_name'] as String?;
            if (newSession['is_active'] == true &&
                classroomId != null &&
                sessionId != null &&
                roomName != null &&
                mounted) {
              final isEnrolled = _classrooms.any((c) => c.id == classroomId);
              if (isEnrolled) {
                _showLiveNotification(classroomId, sessionId, roomName);
              }
            }
          },
        )
        .subscribe();
  }

  Future<void> _loadUnread() async {
    try {
      final count = await _appNotifService.getUnreadCount();
      if (mounted) setState(() => _unreadCount = count);
    } catch (_) {}
  }

  @override
  void dispose() {
    NotificationService().removeListener(_onHomeworkNotification);
    NotificationService().removeListener(_onReplyNotification);

    if (_classroomChannel != null) {
      Supabase.instance.client.removeChannel(_classroomChannel!);
    }
    _animationController.dispose();
    super.dispose();
  }

  void _onHomeworkNotification() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('New homework assigned!'),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _loadHomeworks();
    }
  }

  void _onReplyNotification() {
    if (mounted && _newReplyClassIds.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('You have a new reply from faculty!'),
          backgroundColor: Colors.blue.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _loadReplyNotificationState();
    }
  }

  Future<void> _loadReplyNotificationState() async {
    if (mounted) {
      setState(() {
        _newReplyClassIds = {};
        _hasNewReply = false;
      });
    }
  }

  Future<void> _loadUserProfile() async {
    final user = await _userService.getUserProfile(widget.userId);
    if (mounted) {
      setState(() => _userProfile = user);
    }
  }

  Future<void> _loadHomeworks() async {
    try {
      final classrooms = await _classService.getEnrolledClassrooms(
        widget.userId,
        widget.userEmail,
      );

      final hws = <Homework>[];
      for (var cls in classrooms) {
        final hw = await _hwService.getByClass(cls.id);
        hws.addAll(hw);
      }

      final submissions = await SubmissionService().getByUser(widget.userId);
      final submittedIds = submissions.map((s) => s.homeworkId).toSet();
      var pending = hws.where((h) => !submittedIds.contains(h.id)).toList();
      final oldCount = _homeworks.length;
      pending = pending.reversed.toList();

      if (mounted) {
        setState(() {
          _classrooms = classrooms;
          _homeworks = pending;
          _expandedClasses.removeWhere(
            (id) => !_classrooms.any((c) => c.id == id),
          );
          _isLoading = false;
        });
        await _loadReplyNotificationState();
        if (pending.length > oldCount) {
          NotificationService().notify();
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Unable to load homework. Please check your internet connection.',
            ),
            backgroundColor: Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showLiveNotification(
    String classroomId,
    String sessionId,
    String roomName,
  ) {
    if (!mounted) return;

    final classroom = _classrooms.firstWhere(
      (c) => c.id == classroomId,
      orElse: () => Classroom(
        id: '',
        name: 'Class',
        ownerEmail: '',
        classCode: '',
        description: '',
        section: '',
        students: [],
        createdAt: DateTime.now(),
      ),
    );

    if (classroom.id.isEmpty) return;

    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.live_tv, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🔴 Live Class Started!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Your teacher started a live session in ${classroom.name}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Colors.redAccent,
        duration: const Duration(seconds: 10),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: SnackBarAction(
          label: 'JOIN',
          textColor: Colors.white,
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => LiveSessionPage(
                  channelName: roomName,
                  role: 'student',
                  sessionId: sessionId,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    HapticFeedback.mediumImpact();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await Supabase.instance.client.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  Widget _buildClassroomCard(Classroom classroom) {
    final pendingCount = _homeworks
        .where((h) => h.classId == classroom.id)
        .length;
    return Card(
      elevation: isDark ? 0 : 2,
      color: isDark ? Colors.grey.shade900 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isDark
            ? const BorderSide(color: Colors.white10)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final result = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => StudentClassroomPage(
                classroom: classroom,
                userEmail: widget.userEmail,
                userId: widget.userId,
              ),
            ),
          );
          if (result == true) {
            _loadHomeworks();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.class_, color: const Color(0xFF667eea), size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      classroom.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (pendingCount > 0)
                    Container(
                      margin: const EdgeInsets.only(left: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade600,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Pending',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Code: ${classroom.classCode}',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white38 : Colors.grey[500],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJoinClassScreen() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF667eea).withOpacity(0.35),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Join a Classroom',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Enter your classroom code\nto connect with your teacher',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.85),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _buildJoinClassForm(),
        ],
      ),
    );
  }

  Widget _buildJoinClassForm() {
    final codeController = TextEditingController();
    final studentIdController = TextEditingController();
    bool isLoading = false;

    InputDecoration _styledDecoration({
      required String label,
      required String hint,
      required IconData icon,
      bool enabled = true,
    }) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFF667eea), size: 21),
        filled: true,
        fillColor: isDark ? Colors.grey.shade900 : const Color(0xFFF5F6FA),
        labelStyle: TextStyle(
          color: isDark ? Colors.white60 : Colors.grey.shade600,
          fontSize: 13,
        ),
        hintStyle: TextStyle(
          color: isDark ? Colors.white30 : Colors.grey.shade400,
          fontSize: 13,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? Colors.white12 : Colors.grey.shade200,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF667eea), width: 1.8),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: isDark ? Colors.white10 : Colors.grey.shade100,
          ),
        ),
      );
    }

    return StatefulBuilder(
      builder: (context, setState) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: codeController,
                obscureText: false,
                decoration: _styledDecoration(
                  label: 'Classroom Code',
                  hint: 'e.g., sAr3O5Cv',
                  icon: Icons.vpn_key_rounded,
                  enabled: !isLoading,
                ),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.5,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                textCapitalization: TextCapitalization.characters,
                maxLength: 8,
                enabled: !isLoading,
                buildCounter:
                    (
                      context, {
                      required currentLength,
                      required isFocused,
                      maxLength,
                    }) => Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: Text(
                        '$currentLength/$maxLength',
                        style: TextStyle(
                          fontSize: 11,
                          color: currentLength == maxLength
                              ? const Color(0xFF667eea)
                              : Colors.grey.shade400,
                          fontWeight: currentLength == maxLength
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ),
              ),
              const SizedBox(height: 14),

              TextField(
                controller: studentIdController,
                decoration: _styledDecoration(
                  label: 'Student ID',
                  hint: 'e.g., 0182320012101175',
                  icon: Icons.badge_rounded,
                  enabled: !isLoading,
                ),
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                keyboardType: TextInputType.text,
                enabled: !isLoading,
              ),
              const SizedBox(height: 28),

              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 54,
                decoration: BoxDecoration(
                  gradient: isLoading
                      ? null
                      : const LinearGradient(
                          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                  color: isLoading ? Colors.grey.shade300 : null,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: isLoading
                      ? []
                      : [
                          BoxShadow(
                            color: const Color(0xFF667eea).withOpacity(0.4),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                ),
                child: ElevatedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () async {
                          final code = codeController.text.trim();
                          final studentId = studentIdController.text.trim();
                          if (code.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a classroom code'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            return;
                          }
                          if (studentId.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter your Student ID'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                            return;
                          }

                          setState(() => isLoading = true);

                          try {
                            final user =
                                Supabase.instance.client.auth.currentUser;
                            final classroom = await _classService.joinClassroom(
                              code,
                              user?.id ?? '',
                              user?.email ?? '',
                              studentId,
                            );

                            if (classroom == null) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: const Text(
                                    'Classroom code not found',
                                  ),
                                  backgroundColor: Colors.red.shade400,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              setState(() => isLoading = false);
                              return;
                            }

                            if (!context.mounted) return;

                            if (!_classrooms.any((c) => c.id == classroom.id)) {
                              this.setState(() {
                                _classrooms.insert(
                                  0,
                                  Classroom(
                                    id: classroom.id,
                                    name: classroom.name,
                                    ownerEmail: classroom.ownerEmail,
                                    classCode: classroom.classCode,
                                    description: classroom.description,
                                    section: classroom.section,
                                    students: classroom.students,
                                    createdAt: classroom.createdAt,
                                  ),
                                );
                              });
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Successfully joined ${classroom.name}!',
                                ),
                                backgroundColor: Colors.green.shade400,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );

                            codeController.clear();
                            setState(() => isLoading = false);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Error joining classroom: $e'),
                                backgroundColor: Colors.red.shade400,
                              ),
                            );
                            setState(() => isLoading = false);
                          }
                        },
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(
                          Icons.login_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                  label: Text(
                    isLoading ? 'Joining...' : 'Join Class',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Ask your teacher for the classroom code',
                    style: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 12.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAIAssistantScreen() {
    return const AiHelperScreen();
  }

  Widget _buildPageContent() {
    switch (_currentTabIndex) {
      case 0:
        return _buildMainContent();
      case 1:
        return _buildJoinClassScreen();
      case 2:
        return _buildAIAssistantScreen();
      default:
        return _buildMainContent();
    }
  }

  Widget _buildBottomNavBar() {
    final clampedIndex = _currentTabIndex.clamp(0, 2);
    return BottomNavigationBar(
      currentIndex: clampedIndex,
      onTap: (index) {
        HapticFeedback.selectionClick();
        setState(() => _currentTabIndex = index);
      },
      type: BottomNavigationBarType.fixed,
      backgroundColor: isDark ? Colors.black : Colors.white,
      elevation: 16,
      selectedItemColor: const Color(0xFF667eea),
      unselectedItemColor: isDark ? Colors.white60 : Colors.grey,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
        BottomNavigationBarItem(
          icon: Icon(Icons.login_rounded),
          label: 'Join Class',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.smart_toy_rounded),
          label: 'AI Helper',
        ),
      ],
    );
  }

  Widget _buildBackgroundDecorations() {
    return Stack(
      children: [
        Positioned(
          top: -80,
          right: -80,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              gradient: _primaryGradient.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          bottom: 100,
          left: -60,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              gradient: _secondaryGradient.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
          ),
        ),
        Positioned(
          top: 200,
          right: 20,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: _primaryGradient.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModernAppBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : null,
        gradient: isDark ? null : _primaryGradient,
        borderRadius: BorderRadius.circular(20),
        border: isDark ? Border.all(color: Colors.white10) : null,
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black
                : const Color(0xFF764ba2).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Builder(
            builder: (context) => IconButton(
              icon: const Icon(
                Icons.menu_rounded,
                color: Colors.white,
                size: 28,
              ),
              onPressed: () => Scaffold.of(context).openDrawer(),
              tooltip: 'Open menu',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'LEARNSPHERE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white, size: 26),
            onPressed: () async {
              await _loadHomeworks();
              await _loadUnread();
            },
            tooltip: 'Refresh',
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context)
                        .push(
                          MaterialPageRoute(
                            builder: (_) => const NotificationsPage(),
                          ),
                        )
                        .then((_) => _loadUnread());
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.notifications,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
              ),
              if (_unreadCount > 0 || _homeworks.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.shade400.withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_hasNewReply)
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Colors.red.shade400,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: _handleLogout,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  Icons.logout_rounded,
                  color: Colors.white.withOpacity(0.95),
                  size: 24,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainContent() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildWelcomeCard(),
            const SizedBox(height: 24),
            _buildSectionTitle('Quick Access'),
            const SizedBox(height: 12),
            _buildQuickAccess(),
            const SizedBox(height: 24),
            _buildSectionTitle('Your Classrooms'),
            const SizedBox(height: 12),
            _classrooms.isEmpty
                ? Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withOpacity(0.05)
                          : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withOpacity(0.1)
                            : Colors.grey.shade200,
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Icon(
                          Icons.school_outlined,
                          color: Colors.grey[500],
                          size: 32,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No classrooms yet',
                          style: TextStyle(
                            color: isDark ? Colors.white70 : Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => setState(() => _currentTabIndex = 1),
                          icon: const Icon(Icons.add),
                          label: const Text('Join a Class'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF667eea),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.2,
                        ),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _classrooms.length,
                    itemBuilder: (context, index) {
                      if (index < 0 || index >= _classrooms.length) {
                        return const SizedBox.shrink();
                      }
                      final classroom = _classrooms[index];
                      return _buildClassroomCard(classroom);
                    },
                  ),
            const SizedBox(height: 24),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAccess() {
    return Row(
      children: [
        Expanded(
          child: _buildQuickAccessCard(
            title: 'C Programming',
            subtitle: 'Master the basics of C',
            icon: Icons.code,
            gradient: const LinearGradient(
              colors: [Color(0xFF2196F3), Color(0xFF21CBF3)],
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CTopicsPage()),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildQuickAccessCard(
            title: 'C++ Programming',
            subtitle: 'OOP and Data Structures',
            icon: Icons.terminal,
            gradient: const LinearGradient(
              colors: [Color(0xFF673AB7), Color(0xFF512DA8)],
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TopicsPage()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAccessCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required LinearGradient gradient,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: isDark ? 0 : 4,
      shadowColor: gradient.colors.first.withOpacity(0.3),
      color: isDark ? Colors.grey.shade900 : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: isDark
            ? const BorderSide(color: Colors.white10)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: gradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeCard() {
    final userName = widget.userEmail.split('@')[0];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : null,
        gradient: isDark
            ? null
            : LinearGradient(
                colors: [Colors.white, Colors.grey.shade50],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(24),
        border: isDark ? Border.all(color: Colors.white10) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: _primaryGradient,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.waving_hand_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, $userName! 👋',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.grey.shade800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: TextStyle(
          color: isDark ? Colors.white70 : Colors.grey.shade700,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildModernDrawer() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Drawer(
      backgroundColor: isDark ? Colors.black : Colors.white,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 50, 24, 24),
            decoration: BoxDecoration(
              gradient: _primaryGradient,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'LEARNSPHERE',
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const ProfilePage(),
                          ),
                        ).then((_) => _loadUserProfile());
                      },
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: _secondaryGradient,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          image: _userProfile?.avatarUrl != null
                              ? DecorationImage(
                                  image: NetworkImage(_userProfile!.avatarUrl!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _userProfile?.avatarUrl == null
                            ? Center(
                                child: Text(
                                  _userProfile?.name != null &&
                                          _userProfile!.name!.isNotEmpty
                                      ? _userProfile!.name![0].toUpperCase()
                                      : widget.userEmail[0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _userProfile?.name ??
                                widget.userEmail.split('@')[0],
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.userEmail,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                _buildDrawerItem(
                  icon: Icons.person_rounded,
                  title: 'My Profile',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfilePage()),
                    ).then((_) => _loadUserProfile());
                  },
                ),
                _buildDrawerItem(
                  icon: Icons.dashboard_rounded,
                  title: 'Dashboard',
                  onTap: () => Navigator.pop(context),
                  isSelected: true,
                ),
                _buildDrawerItem(
                  icon: Icons.settings_rounded,
                  title: 'Settings',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SettingsPage()),
                    );
                  },
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Text(
                    'Development Team',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                _buildDeveloperTile(
                  'Burhan Ahmad',
                  'BSc in CSE\nID: 0182320012101178',
                  'burhan.sug02@gmail.com',
                  _primaryGradient,
                ),
                _buildDeveloperTile(
                  'Tamzid Hossain Chowdhury',
                  'BSc in CSE\nID: 0182320012101173',
                  'cse_0182320012101178@lus.ac.bd',
                  _secondaryGradient,
                ),
                _buildDeveloperTile(
                  'Kanij Fatema',
                  'BSc in CSE\nID: 0182320012101175',
                  'fatemakanij696@gmail.com',
                  LinearGradient(
                    colors: [Colors.pink.shade400, Colors.orange.shade400],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            child: Text(
              'v1.0.0',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: isSelected ? _primaryGradient : null,
            borderRadius: BorderRadius.circular(14),
            color: isSelected ? null : Colors.transparent,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ? Colors.white : Colors.grey.shade600,
                size: 22,
              ),
              const SizedBox(width: 16),
              Text(
                title,
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : (isDark ? Colors.white70 : Colors.grey.shade700),
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
              if (isSelected) const Spacer(),
              if (isSelected)
                const Icon(Icons.check_rounded, color: Colors.white, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeveloperTile(
    String name,
    String details,
    String email,
    LinearGradient avatarColor,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: avatarColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                name.split(' ').map((n) => n[0]).take(2).join().toUpperCase(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  details.split('\n')[1],
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                ),
                Text(
                  email,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.transparent,
      drawer: _buildModernDrawer(),
      body: Container(
        decoration: isDark
            ? const BoxDecoration(color: Colors.black)
            : const BoxDecoration(gradient: _backgroundGradient),
        child: SafeArea(
          child: Stack(
            children: [
              if (!isDark) _buildBackgroundDecorations(),
              Column(
                children: [
                  if (_currentTabIndex != 2) _buildModernAppBar(),
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _buildPageContent(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }
}

extension LinearGradientExtension on LinearGradient {
  LinearGradient withOpacity(double opacity) {
    return LinearGradient(
      colors: colors.map((c) => c.withOpacity(opacity)).toList(),
      begin: begin,
      end: end,
      stops: stops,
      tileMode: tileMode,
      transform: transform,
    );
  }
}
