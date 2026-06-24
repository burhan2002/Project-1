import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../models/material.dart' as material_model;
import '../../models/notice.dart';
import '../../models/question.dart';
import '../../models/classroom.dart';
import '../../services/class_service.dart';
import '../../models/homework.dart';
import '../../services/homework_service.dart';
import '../../services/material_service.dart';
import '../../services/notice_service.dart';
import '../../services/question_service.dart';
import '../../models/submission.dart';
import '../../services/submission_service.dart';
import '../material_detail_page.dart';
import 'create_homework_page.dart';
import 'homework_submissions_page.dart';
import 'attendance_page.dart';
import 'quiz_list_page.dart';
import '../../services/download_service.dart';
import '../../services/app_notification_service.dart';
import '../../models/app_user.dart';
import '../../services/live_session_service.dart';
import '../live_session_page.dart';

class ClassDetailPage extends StatefulWidget {
  final Classroom classroom;
  final int initialTabIndex;

  const ClassDetailPage({
    super.key,
    required this.classroom,
    this.initialTabIndex = 0,
  });

  @override
  State<ClassDetailPage> createState() => _ClassDetailPageState();
}

class _ClassDetailPageState extends State<ClassDetailPage> {
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  late Classroom _cls;
  final _classService = ClassService();
  final _hwService = HomeworkService();
  final _materialService = MaterialService();
  final _questionService = QuestionService();
  final _noticeService = NoticeService();
  final _submissionService = SubmissionService();
  final _notificationService = AppNotificationService();
  final _liveService = LiveSessionService();
  final _noticeCtrl = TextEditingController();

  List<Homework> _homeworks = [];
  List<material_model.StudyMaterial> _materials = [];
  List<Question> _questions = [];
  List<Notice> _notices = [];
  bool _isLoading = true;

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
    _cls = widget.classroom;
    _initData();
  }

  Future<void> _initData() async {
    await _classService.ensureTeacherMembership(_cls.id);
    _loadData();
  }

  @override
  void dispose() {
    _noticeCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      await Future.wait([
        _loadHomeworks(updateLoading: false),
        _loadMaterials(updateLoading: false),
        _loadQuestions(updateLoading: false),
        _loadNotices(updateLoading: false),
      ]);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Some class data failed to load: $e', isError: true),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadHomeworks({bool updateLoading = true}) async {
    if (updateLoading && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final homeworks = await _hwService.getByClass(_cls.id);
      homeworks.sort(
        (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
      if (mounted) {
        setState(() {
          _homeworks = homeworks;
          if (updateLoading) _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && updateLoading) {
        setState(() => _isLoading = false);
      }
      rethrow;
    }
  }

  Future<void> _loadMaterials({bool updateLoading = true}) async {
    if (updateLoading && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final materials = await _materialService.getMaterials(_cls.id);
      materials.sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
      if (mounted) {
        setState(() {
          _materials = materials;
          if (updateLoading) _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && updateLoading) {
        setState(() => _isLoading = false);
      }
      rethrow;
    }
  }

  Future<void> _loadQuestions({bool updateLoading = true}) async {
    if (updateLoading && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final questions = await _questionService.getByClass(_cls.id);
      questions.sort((a, b) => b.askedAt.compareTo(a.askedAt));
      if (mounted) {
        setState(() {
          _questions = questions;
          if (updateLoading) _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && updateLoading) {
        setState(() => _isLoading = false);
      }
      rethrow;
    }
  }

  Future<void> _loadNotices({bool updateLoading = true}) async {
    if (updateLoading && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final notices = await _noticeService.getByClass(_cls.id);
      notices.sort((a, b) => b.postedAt.compareTo(a.postedAt));
      if (mounted) {
        setState(() {
          _notices = notices;
          if (updateLoading) _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted && updateLoading) {
        setState(() => _isLoading = false);
      }
      rethrow;
    }
  }

  Future<void> _addNotice() async {
    final content = _noticeCtrl.text.trim();
    if (content.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Please write a notice first', isError: true),
        );
      }
      return;
    }

    final userEmail =
        Supabase.instance.client.auth.currentUser?.email?.toLowerCase() ?? '';
    final notice = Notice(
      id: Uuid().v4(),
      classId: _cls.id,
      content: content,
      authorEmail: userEmail,
      postedAt: DateTime.now(),
    );

    try {
      await _noticeService.addNotice(notice);

      try {
        final studentIds = await _classService.getEnrolledStudentUserIds(
          _cls.id,
        );
        for (final studentId in studentIds) {
          await _notificationService.sendNotification(
            recipientUserId: studentId,
            type: 'notice',
            title: 'New Notice: ${_cls.name}',
            body: content,
            classroomId: _cls.id,
            data: {'notice_id': notice.id},
          );
        }
      } catch (notiError) {
        debugPrint('Failed to send notice notifications: $notiError');
      }

      _noticeCtrl.clear();
      await _loadNotices(updateLoading: false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Notice posted successfully', isSuccess: true),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Failed to post notice: $e', isError: true),
        );
      }
    }
  }

  SnackBar _buildSnackBar(
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    return SnackBar(
      content: Text(message),
      backgroundColor: isError
          ? Colors.red.shade400
          : isSuccess
          ? Colors.green.shade400
          : Colors.grey.shade800,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    );
  }

  Future<void> _removeStudent(String email) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Student'),
        content: Text(
          'Are you sure you want to remove $email from this class?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await _classService.removeStudent(_cls.id, email);
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Student removed successfully', isSuccess: true),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Failed to remove student: $e', isError: true),
        );
      }
    }
  }

  void _showStudentProfile(AppUser student) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 350,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey.shade900 : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  gradient: _primaryGradient,
                  shape: BoxShape.circle,
                ),
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: isDark ? Colors.black : Colors.white,
                  backgroundImage: student.avatarUrl != null
                      ? NetworkImage(student.avatarUrl!)
                      : null,
                  child: student.avatarUrl == null
                      ? Icon(
                          Icons.person,
                          size: 50,
                          color: Colors.grey.shade400,
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                student.name ?? student.email,
                style: TextStyle(
                  fontSize: (student.name == null) ? 18 : 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              if (student.name != null)
                Text(
                  student.email,
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark ? Colors.white60 : Colors.grey.shade600,
                  ),
                ),
              const SizedBox(height: 24),
              _buildProfileDetail(
                Icons.badge_outlined,
                'Full Name',
                student.fullName ?? 'Not provided',
              ),
              if (student.role != 'faculty' && student.role != 'teacher') ...[
                const SizedBox(height: 12),
                _buildProfileDetail(
                  Icons.numbers_rounded,
                  student.role == 'student' ? 'Student ID' : 'ID',
                  student.studentId ?? 'Not provided',
                ),
              ],
              const SizedBox(height: 12),
              _buildProfileDetail(
                Icons.info_outline_rounded,
                'Bio',
                student.bio ?? 'No bio available',
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF667eea),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'Close',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileDetail(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFF667eea)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white70 : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _createHomework() async {
    HapticFeedback.mediumImpact();
    final newId = Uuid().v4();
    final hw = await Navigator.of(context).push<Homework>(
      MaterialPageRoute(
        builder: (_) => CreateHomeworkPage(classId: _cls.id, initialId: newId),
      ),
    );
    if (hw != null) {
      await _loadHomeworks();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('✅ Homework created successfully', isSuccess: true),
        );
      }
    }
  }

  Future<void> _startLiveClass() async {
    HapticFeedback.heavyImpact();

    try {
      var session = await _liveService.getActiveSession(_cls.id);

      if (session == null) {
        final userEmail =
            Supabase.instance.client.auth.currentUser?.email ?? '';
        session = await _liveService.startSession(
          classroomId: _cls.id,
          classCode: _cls.classCode,
          teacherEmail: userEmail,
        );
      }

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => LiveSessionPage(
              channelName: session!.roomName,
              role: 'teacher',
              sessionId: session.id,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Failed to start live class: $e', isError: true),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DefaultTabController(
      length: 4,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
      child: Scaffold(
        backgroundColor: isDark ? Colors.black : Colors.white,
        body: Container(
          decoration: isDark
              ? const BoxDecoration(color: Colors.black)
              : const BoxDecoration(gradient: _backgroundGradient),
          child: SafeArea(
            child: Column(
              children: [
                _buildModernAppBar(),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildHomeworksTab(),
                      _buildMaterialsTab(),
                      _buildQuestionsTab(),
                      _buildNoticesTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _startLiveClass,
          label: const Text(
            'Live',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          icon: const Icon(Icons.videocam_rounded),
          backgroundColor: Colors.redAccent,
          foregroundColor: Colors.white,
        ),
      ),
    );
  }

  Widget _buildModernAppBar() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: isDark ? null : _primaryGradient,
            color: isDark ? Colors.black : null,
            borderRadius: BorderRadius.circular(20),
            border: isDark
                ? Border.all(color: Colors.white.withOpacity(0.2))
                : null,
            boxShadow: isDark
                ? []
                : [
                    BoxShadow(
                      color: const Color(0xFF764ba2).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
          ),
          child: Row(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(context);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _cls.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: Colors.white,
                  ),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    _loadHomeworks();
                    _loadMaterials();
                    _loadQuestions();
                    _loadNotices();
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.refresh,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _createHomework,
                      child: Container(
                        width: 105,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.assignment_add,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'Add HW',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => QuizListPage(classroom: _cls),
                          ),
                        );
                      },
                      child: Container(
                        width: 105,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.quiz_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            const Text(
                              'Quizzes',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            gradient: isDark ? null : _primaryGradient,
            color: isDark ? Colors.black : null,
            border: isDark
                ? Border.symmetric(
                    horizontal: BorderSide(
                      color: Colors.white.withOpacity(0.2),
                    ),
                  )
                : null,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.assignment, size: 18, color: Colors.white),
                child: Text('Homeworks', style: TextStyle(color: Colors.white)),
              ),
              Tab(
                icon: Icon(Icons.description, size: 18, color: Colors.white),
                child: Text('Materials', style: TextStyle(color: Colors.white)),
              ),
              Tab(
                icon: Icon(
                  Icons.question_answer,
                  size: 18,
                  color: Colors.white,
                ),
                child: Text('Questions', style: TextStyle(color: Colors.white)),
              ),
              Tab(
                icon: Icon(Icons.campaign, size: 18, color: Colors.white),
                child: Text('Notices', style: TextStyle(color: Colors.white)),
              ),
            ],
            dividerColor: Colors.transparent,
            labelStyle: TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
              color: Colors.white,
            ),
            unselectedLabelStyle: TextStyle(
              fontWeight: FontWeight.w400,
              fontSize: 13,
              color: Colors.white,
            ),
            indicatorColor: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _buildNoticesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _noticeCtrl,
                  decoration: InputDecoration(
                    hintText: 'Write a notice for the class...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  minLines: 1,
                  maxLines: 3,
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _addNotice,
                icon: const Icon(Icons.send),
                label: const Text('Post'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF667eea),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 16,
                    horizontal: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _notices.isEmpty
              ? Center(
                  child: Text(
                    'No notices yet',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _notices.length,
                  itemBuilder: (context, index) {
                    final notice = _notices[index];
                    return Card(
                      color: isDark ? Colors.grey.shade900 : Colors.white,
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: isDark
                            ? BorderSide(color: Colors.white.withOpacity(0.1))
                            : BorderSide.none,
                      ),
                      child: ListTile(
                        leading: const Icon(
                          Icons.campaign,
                          color: Color(0xFF667eea),
                        ),
                        title: Text(
                          notice.content,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        subtitle: Text(
                          'By ${notice.authorEmail} • ${_formatDate(notice.postedAt)}',
                          style: TextStyle(
                            color: isDark
                                ? Colors.white60
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHomeworksTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildClassInfoCard(),
          const SizedBox(height: 20),
          _buildStudentsSection(),
          const SizedBox(height: 20),
          _buildHomeworksSection(),
        ],
      ),
    );
  }

  Widget _buildMaterialsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildMaterialsSection()],
      ),
    );
  }

  Widget _buildQuestionsTab() {
    return Column(
      children: [
        Expanded(
          child: _questions.isEmpty
              ? Center(
                  child: Text(
                    'No questions yet',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.grey[600],
                      fontSize: 16,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _questions.length,
                  itemBuilder: (context, index) {
                    return _buildQuestionTile(_questions[index]);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildQuestionTile(Question question) {
    if (question.authorEmail.isEmpty) {
      print('DEBUG: Question id=${question.id} has empty authorEmail!');
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isDark
            ? Border.all(color: Colors.white.withOpacity(0.1))
            : null,
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF667eea).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  (question.authorEmail.isNotEmpty
                      ? question.authorEmail[0].toUpperCase()
                      : '?'),
                  style: const TextStyle(
                    color: Color(0xFF667eea),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      question.authorEmail,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    Text(
                      _formatDate(question.askedAt),
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            question.question,
            style: TextStyle(
              fontSize: 16,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
          if (question.replies.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              '${question.replies.length} ${question.replies.length == 1 ? 'reply' : 'replies'}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            ...question.replies.map((reply) => _buildReplyTile(reply)),
          ] else ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () => _replyToQuestion(question),
                icon: const Icon(Icons.reply, size: 16),
                label: const Text('Reply'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF667eea),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  textStyle: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReplyTile(Reply reply) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF11998e).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  reply.authorEmail[0].toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF11998e),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reply.authorEmail,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    Text(
                      _formatDate(reply.repliedAt),
                      style: TextStyle(color: Colors.grey[600], fontSize: 10),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            reply.reply,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _replyToQuestion(Question question) async {
    final TextEditingController replyController = TextEditingController();
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reply to Question'),
        content: TextField(
          controller: replyController,
          decoration: const InputDecoration(
            hintText: 'Type your reply here...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (Navigator.canPop(dialogContext)) {
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final reply = replyController.text.trim();
              final userEmail =
                  Supabase.instance.client.auth.currentUser?.email
                      ?.toLowerCase() ??
                  '';
              debugPrint('[DEBUG] Current user email for reply: ' + userEmail);
              if (reply.isNotEmpty) {
                final newReply = Reply(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  authorEmail: userEmail,
                  reply: reply,
                );
                await _questionService.addReply(question.id, newReply);
                await _loadQuestions();
                if (!mounted) return;
                if (Navigator.canPop(dialogContext)) {
                  Navigator.pop(dialogContext);
                }
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Reply posted successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              }
            },
            child: const Text('Reply'),
          ),
        ],
      ),
    );
    replyController.dispose();
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    if (difference.inDays > 0) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    } else {
      return 'Just now';
    }
  }

  Widget _buildClassInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.black : null,
        gradient: isDark ? null : _primaryGradient,
        borderRadius: BorderRadius.circular(20),
        border: isDark
            ? Border.all(color: Colors.white.withOpacity(0.1))
            : null,
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: const Color(0xFF764ba2).withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.class_outlined,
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
                      'Class Details',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _cls.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark
                    ? Colors.white.withOpacity(0.1)
                    : Colors.white.withOpacity(0.2),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.vpn_key_rounded,
                      color: Colors.white.withOpacity(0.9),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Classroom Code',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(
                              _cls.classCode,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2,
                                fontFamily: 'monospace',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.5),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Share with students',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.8),
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          await Clipboard.setData(
                            ClipboardData(text: _cls.classCode),
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              _buildSnackBar(
                                'Code "${_cls.classCode}" copied!',
                                isSuccess: true,
                              ),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.copy_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentsSection() {
    return FutureBuilder<List<AppUser>>(
      future: _classService.getEnrolledStudentProfiles(_cls.id),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const Icon(Icons.error_outline, color: Colors.red),
                const SizedBox(height: 8),
                Text(
                  'Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ),
          );
        }
        final students = snapshot.data ?? [];
        print('[DEBUG] Enrolled students for class ${_cls.id}: $students');
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? Colors.black : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: isDark
                ? Border.all(color: Colors.white.withOpacity(0.1))
                : null,
            boxShadow: isDark
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: _secondaryGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.people,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Enrolled Students',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black,
                    ),
                  ),
                  const Spacer(),
                  ElevatedButton.icon(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AttendancePage(classroom: _cls),
                        ),
                      );
                    },
                    icon: const Icon(Icons.fact_check, size: 16),
                    label: const Text('Attendance'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF667eea),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              students.isEmpty
                  ? Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.05)
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? Colors.white10 : Colors.grey.shade200,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.grey.shade400,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'No students enrolled yet',
                            style: TextStyle(
                              color: isDark
                                  ? Colors.white60
                                  : Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: students.map((student) {
                        return GestureDetector(
                          onTap: () => _showStudentProfile(student),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withOpacity(0.05)
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.1)
                                    : Colors.grey.shade200,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    gradient: _secondaryGradient,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    (student.name ?? student.email).isNotEmpty
                                        ? (student.name ?? student.email)[0]
                                              .toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    student.name ?? student.email,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark
                                          ? Colors.white70
                                          : Colors.grey.shade700,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: () => _removeStudent(student.email),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade50.withOpacity(
                                        isDark ? 0.1 : 1,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.close,
                                      size: 14,
                                      color: Colors.red.shade400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHomeworksSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: _secondaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.assignment,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Assignments',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const Spacer(),
              if (_isLoading)
                const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _isLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  ),
                )
              : _homeworks.isEmpty
              ? Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black45 : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.grey.shade200,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.assignment_outlined,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No homework assigned yet',
                        style: TextStyle(
                          color: isDark ? Colors.white60 : Colors.grey.shade600,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tap the button below to create one',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _homeworks.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _buildHomeworkCard(_homeworks[index], index);
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildHomeworkCard(Homework hw, int index) {
    return FutureBuilder<List<String>>(
      future: _classService.getEnrolledStudents(_cls.id),
      builder: (context, studentSnapshot) {
        final students = studentSnapshot.data ?? [];
        return FutureBuilder<List<Submission>>(
          future: _submissionService.getByHomework(hw.id),
          builder: (context, submissionSnapshot) {
            final submissions = submissionSnapshot.data ?? [];
            final submittedCount = submissions.length;
            final totalStudents = students.length;
            final pendingCount = totalStudents - submittedCount;

            return AnimatedContainer(
              duration: Duration(milliseconds: 300 + (index * 100)),
              curve: Curves.easeOutBack,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [Colors.grey.shade900, Colors.black]
                        : [
                            Colors.white,
                            const Color(0xFF667eea).withOpacity(0.05),
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? Colors.white10 : Colors.grey.shade200,
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            gradient: _secondaryGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.assignment_turned_in,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hw.title,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey.shade800,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (hw.createdAt != null)
                                Text(
                                  'Assigned: ${hw.createdAt!.day}/${hw.createdAt!.month}/${hw.createdAt!.year}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              if (hw.deadline != null)
                                Text(
                                  'Due: ${hw.deadline!.day}/${hw.deadline!.month}/${hw.deadline!.year}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.red.shade400,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => _editHomeworkDeadline(hw),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.edit,
                                size: 16,
                                color: Colors.grey.shade400,
                              ),
                            ),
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
                            child: Text(
                              'Pending ($pendingCount)',
                              style: const TextStyle(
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
                      'Submitted: $submittedCount / $totalStudents',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 12),

                    Text(
                      hw.description,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        height: 1.4,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: submittedCount == totalStudents
                                ? Colors.green.shade50
                                : Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: submittedCount == totalStudents
                                  ? Colors.green.shade200
                                  : Colors.orange.shade200,
                            ),
                          ),
                          child: Text(
                            '$submittedCount/$totalStudents submitted',
                            style: TextStyle(
                              color: submittedCount == totalStudents
                                  ? Colors.green.shade700
                                  : Colors.orange.shade700,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (pendingCount > 0)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Text(
                              '$pendingCount pending',
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                HomeworkSubmissionsPage(homework: hw),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF667eea),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.people, size: 16),
                        label: const Text(
                          'View Submissions',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _editHomeworkDeadline(Homework hw) async {
    HapticFeedback.selectionClick();
    final picked = await showDatePicker(
      context: context,
      initialDate: hw.deadline ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: const Color(0xFF667eea),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.grey.shade800,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final updatedHw = Homework(
        id: hw.id,
        title: hw.title,
        description: hw.description,
        classId: hw.classId,
        assignedBy: hw.assignedBy,
        instructions: hw.instructions ?? <String, dynamic>{},
        attachments: hw.attachments ?? <String, dynamic>{},
        deadline: picked,
      );
      await _hwService.add(updatedHw);
      await _loadHomeworks();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(_buildSnackBar('Deadline updated', isSuccess: true));
      }
    }
  }

  Widget _buildMaterialsSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: _secondaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.library_books,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Course Materials',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              const Spacer(),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF667eea).withOpacity(0.4),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: _addMaterial,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Add Material'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF667eea),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _materials.isEmpty
              ? Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black45 : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.white10 : Colors.grey.shade200,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.library_books_outlined,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No materials shared yet',
                        style: TextStyle(
                          color: isDark ? Colors.white60 : Colors.grey.shade600,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _materials.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    return _buildMaterialCard(_materials[index]);
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildMaterialCard(material_model.StudyMaterial material) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MaterialDetailPage(material: material),
            ),
          );
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey.shade900 : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white10 : Colors.grey.shade200,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: _secondaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.insert_drive_file,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      material.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.grey.shade800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      material.description,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white70 : Colors.grey.shade600,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (material.fileUrl != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          material.fileUrl!.split(RegExp(r"[\\/]")).last,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () async {
                    HapticFeedback.lightImpact();
                    final url = material.fileUrl;
                    if (url == null || url.isEmpty) return;
                    final fileName = url.split(RegExp(r"[\\/]")).last;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Downloading material...'),
                        duration: Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );

                    try {
                      final path = await DownloadService.downloadFile(
                        url: url,
                        fileName: fileName,
                        openAfterDownload: true,
                      );
                      if (context.mounted && path != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '✅ Saved to phone: ${path.split("/").last}',
                            ),
                            backgroundColor: Colors.green,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Download failed: $e'),
                            backgroundColor: Colors.red,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      }
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF11998e).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.download_rounded,
                      color: Color(0xFF11998e),
                      size: 18,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _deleteMaterial(material),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.delete,
                      color: Colors.red,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<int> _getAndroidSdkInt() async {
    if (!Platform.isAndroid) return 0;
    try {
      const channel = MethodChannel('flutter/system');
      final int? sdk = await channel.invokeMethod<int>('getAndroidSdkInt');
      return sdk ?? 0;
    } catch (_) {
      return 33;
    }
  }

  Future<void> _addMaterial() async {
    print('Add Material button pressed');
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String? selectedPath;
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          backgroundColor: isDark ? Colors.black : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: _secondaryGradient,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.attach_file,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Add Course Material',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              _buildDialogTextField(titleCtrl, 'Title', Icons.title),
              const SizedBox(height: 12),
              _buildDialogTextField(
                descCtrl,
                'Description',
                Icons.description,
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      selectedPath != null
                          ? selectedPath!.split(RegExp(r"[\/]")).last
                          : 'No file chosen',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.attach_file, size: 16),
                    label: const Text('Select File'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF667eea),
                    ),
                    onPressed: () async {
                      HapticFeedback.selectionClick();
                      final user = Supabase.instance.client.auth.currentUser;
                      if (user == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please log in to upload files.'),
                          ),
                        );
                        return;
                      }

                      if (!kIsWeb) {
                        bool granted = false;
                        if (Platform.isAndroid) {
                          final sdkInt = await _getAndroidSdkInt();
                          if (sdkInt >= 33) {
                            final images = await Permission.photos.request();
                            final videos = await Permission.videos.request();
                            final audio = await Permission.audio.request();
                            granted =
                                images.isGranted ||
                                videos.isGranted ||
                                audio.isGranted;
                          } else {
                            final status = await Permission.storage.request();
                            granted = status.isGranted;
                          }
                        } else {
                          granted = true;
                        }

                        if (!granted) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'Storage permission denied. Please enable it in Settings.',
                                ),
                                action: SnackBarAction(
                                  label: 'Settings',
                                  onPressed: openAppSettings,
                                ),
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          }
                          return;
                        }
                      }

                      try {
                        final pickResult = await FilePicker.platform
                            .pickFiles();
                        if (pickResult != null) {
                          final file = pickResult.files.single;
                          if (kIsWeb) {
                            if (file.bytes != null) {
                              final fileName = file.name;
                              final filePath = 'uploads/$fileName';
                              try {
                                await Supabase.instance.client.storage
                                    .from('submissions')
                                    .uploadBinary(
                                      filePath,
                                      file.bytes!,
                                      fileOptions: const FileOptions(
                                        upsert: true,
                                      ),
                                    );
                                final publicUrl = Supabase
                                    .instance
                                    .client
                                    .storage
                                    .from('submissions')
                                    .getPublicUrl(filePath);
                                setState(() {
                                  selectedPath = publicUrl;
                                });
                              } catch (uploadErr) {
                                setState(() {
                                  selectedPath = 'Upload failed: $uploadErr';
                                });
                              }
                            } else {
                              setState(() {
                                selectedPath = 'No file data';
                              });
                            }
                          } else {
                            if (file.path != null) {
                              try {
                                final fileBytes = await File(
                                  file.path!,
                                ).readAsBytes();
                                final fileName = file.name;
                                final filePath = 'uploads/$fileName';

                                await Supabase.instance.client.storage
                                    .from('submissions')
                                    .uploadBinary(
                                      filePath,
                                      fileBytes,
                                      fileOptions: const FileOptions(
                                        upsert: true,
                                      ),
                                    );
                                final publicUrl = Supabase
                                    .instance
                                    .client
                                    .storage
                                    .from('submissions')
                                    .getPublicUrl(filePath);
                                setState(() {
                                  selectedPath = publicUrl;
                                });
                              } catch (e) {
                                setState(() {
                                  selectedPath = 'Upload failed: $e';
                                });
                              }
                            } else {
                              setState(() {
                                selectedPath = 'Could not read file';
                              });
                            }
                          }
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            _buildSnackBar(
                              'Failed to pick file: $e',
                              isError: true,
                            ),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancel',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF667eea).withOpacity(0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx, {
                  'title': titleCtrl.text.trim(),
                  'description': descCtrl.text.trim(),
                  'fileUrl': selectedPath ?? '',
                }),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF667eea),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text('Add'),
              ),
            ),
          ],
        ),
      ),
    );
    if (result != null &&
        result.containsKey('title') &&
        result['title']!.isNotEmpty) {
      final user = Supabase.instance.client.auth.currentUser;
      final material = material_model.StudyMaterial(
        id: Uuid().v4(),
        title: result['title']!,
        description: result['description'] ?? '',
        classId: _cls.id,
        fileUrl: result['fileUrl'] != null && result['fileUrl']!.isNotEmpty
            ? result['fileUrl']
            : null,
        assignedBy: user?.email,
      );
      print('Attempting to add material: ' + material.toJson().toString());
      try {
        await _materialService.addMaterial(material);
        print('Material added successfully');

        try {
          final studentIds = await _classService.getEnrolledStudentUserIds(
            _cls.id,
          );
          for (final studentId in studentIds) {
            await _notificationService.sendNotification(
              recipientUserId: studentId,
              type: 'material',
              title: 'New Material: ${material.title}',
              body: 'New study material has been uploaded to ${_cls.name}.',
              classroomId: _cls.id,
              data: {'material_id': material.id},
            );
          }
        } catch (notiError) {
          debugPrint('Failed to send material notifications: $notiError');
        }
      } catch (e) {
        print('Error adding material: ' + e.toString());
      }
      await _loadMaterials();
      print(
        'Materials after load: ' +
            _materials.map((m) => m.toJson().toString()).join("\n"),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          _buildSnackBar('Material added successfully', isSuccess: true),
        );
      }
    }
    titleCtrl.dispose();
    descCtrl.dispose();
  }

  Widget _buildDialogTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            style: TextStyle(fontSize: 14, color: Colors.grey.shade800),
            decoration: InputDecoration(
              hintText: 'Enter $label',
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
              prefixIcon: Container(
                margin: const EdgeInsets.all(10),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  gradient: _secondaryGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: Colors.white),
              ),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _deleteMaterial(material_model.StudyMaterial material) async {
    HapticFeedback.selectionClick();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? Colors.black : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.warning_amber_rounded,
                color: Colors.red,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Delete Material?',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
          ],
        ),
        content: Text(
          'Remove "${material.title}"?',
          style: TextStyle(color: Colors.grey.shade600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.red.shade400.withOpacity(0.4),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade400,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text('Delete'),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _materialService.deleteMaterial(material.id!);
      await _loadMaterials();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(_buildSnackBar('Material deleted', isSuccess: true));
      }
    }
  }
}
