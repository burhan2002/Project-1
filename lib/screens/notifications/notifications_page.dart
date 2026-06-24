import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/app_notification.dart';
import '../faculty/class_detail_page.dart';
import '../home/student_classroom_page.dart';
import '../../services/app_notification_service.dart';
import '../../services/class_service.dart';
import '../../services/quiz_service.dart';
import '../faculty/quiz_builder_page.dart';
import '../student/take_quiz_page.dart';
import '../../services/live_session_service.dart';
import '../live_session_page.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _service = AppNotificationService();
  final _classService = ClassService();
  final _dateFmt = DateFormat('yyyy-MM-dd HH:mm');

  bool _loading = true;
  List<AppNotification> _items = [];

  RealtimeChannel? _channel;

  static const _primaryGradient = LinearGradient(
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  void initState() {
    super.initState();
    _load();
    _subscribeRealtime();
  }

  @override
  void dispose() {
    if (_channel != null) {
      Supabase.instance.client.removeChannel(_channel!);
    }
    super.dispose();
  }

  void _subscribeRealtime() {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) return;

    _channel = Supabase.instance.client
        .channel('public:app_notifications:$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'app_notifications',
          callback: (_) {
            if (mounted) _load(silent: true);
          },
        )
        .subscribe();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final items = await _service.getNotifications();
      if (mounted) setState(() => _items = items);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load notifications: $e')),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'homework':
        return Icons.assignment;
      case 'notice':
        return Icons.campaign;
      case 'material':
        return Icons.description;
      case 'quiz':
        return Icons.quiz_rounded;
      case 'question_reply':
        return Icons.question_answer;
      default:
        return Icons.notifications;
    }
  }

  Future<void> _openNotification(AppNotification n) async {
    HapticFeedback.selectionClick();
    await _service.markRead(n.id);

    final role =
        Supabase.instance.client.auth.currentUser?.userMetadata?['role'] ??
        'student';
    final classId = n.classroomId ?? (n.data['classroom_id'] as String?);
    if (classId == null || classId.isEmpty) return;

    final cls = await _classService.getById(classId);
    if (cls == null || !mounted) return;

    if (n.type == 'quiz') {
      final quizId = n.data['quiz_id'] as String?;
      if (quizId != null) {
        final quizForm = await QuizService().getQuizById(quizId);
        if (quizForm != null && mounted) {
          final uid = Supabase.instance.client.auth.currentUser?.id ?? '';
          if (role == 'faculty') {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => QuizBuilderPage(classroom: cls, quiz: quizForm),
              ),
            );
          } else {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    TakeQuizPage(classroom: cls, quiz: quizForm, userId: uid),
              ),
            );
          }
          return;
        }
      }
    }

    if (n.type == 'live_class' || n.type == 'live_session') {
      final liveService = LiveSessionService();
      final session = await liveService.getActiveSession(classId);
      if (session != null && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => LiveSessionPage(
              channelName: session.roomName,
              role: role == 'faculty' ? 'teacher' : 'student',
              sessionId: session.id,
            ),
          ),
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('This live class has already ended.'),
              backgroundColor: Colors.orange,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
      return;
    }

    int facultyTabIndex = 0;
    int studentTabIndex = 0;

    if (n.type == 'homework') {
      facultyTabIndex = 0;
      studentTabIndex = 1;
    } else if (n.type == 'material') {
      facultyTabIndex = 1;
      studentTabIndex = 2;
    } else if (n.type == 'question_reply') {
      facultyTabIndex = 2;
      studentTabIndex = 3;
    } else if (n.type == 'notice') {
      facultyTabIndex = 3;
      studentTabIndex = 0;
    }

    if (role == 'faculty') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              ClassDetailPage(classroom: cls, initialTabIndex: facultyTabIndex),
        ),
      );
      return;
    }

    final email =
        Supabase.instance.client.auth.currentUser?.email?.toLowerCase() ?? '';
    final uid = Supabase.instance.client.auth.currentUser?.id ?? '';
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentClassroomPage(
          classroom: cls,
          userEmail: email,
          userId: uid,
          initialTabIndex: studentTabIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Notifications'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: _primaryGradient),
        ),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Mark all read',
            onPressed: () async {
              await _service.markAllRead();
              await _load(silent: true);
            },
            icon: const Icon(Icons.done_all),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : () => _load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
          ? Center(
              child: Text(
                'No notifications yet',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final n = _items[index];
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ListTile(
                    leading: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        CircleAvatar(
                          backgroundColor: const Color(
                            0xFF667eea,
                          ).withOpacity(0.12),
                          child: Icon(
                            _iconFor(n.type),
                            color: const Color(0xFF667eea),
                          ),
                        ),
                        if (!n.isRead)
                          const Positioned(
                            right: -2,
                            top: -2,
                            child: CircleAvatar(
                              radius: 6,
                              backgroundColor: Colors.red,
                            ),
                          ),
                      ],
                    ),
                    title: Text(
                      n.title,
                      style: TextStyle(
                        fontWeight: n.isRead
                            ? FontWeight.w600
                            : FontWeight.w800,
                      ),
                    ),
                    subtitle: Text(
                      '${n.body}\n${_dateFmt.format(n.createdAt)}',
                    ),
                    isThreeLine: true,
                    onTap: () => _openNotification(n),
                  ),
                );
              },
            ),
    );
  }
}
