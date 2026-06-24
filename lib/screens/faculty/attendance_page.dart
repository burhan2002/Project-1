import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/classroom.dart';
import '../../services/attendance_service.dart';
import '../../services/attendance_pdf_service.dart';
import '../../services/class_service.dart';

class AttendancePage extends StatefulWidget {
  final Classroom classroom;
  const AttendancePage({super.key, required this.classroom});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage>
    with SingleTickerProviderStateMixin {
  final _svc = AttendanceService();
  final _dateFmt = DateFormat('yyyy-MM-dd');

  bool _loading = true;
  bool _saving = false;
  bool _pdfLoading = false;

  DateTime _selectedDate = DateTime.now();
  String? _sessionId;

  List<AttendanceStudentRow> _students = [];
  List<AttendanceStudentSummary> _summary = [];
  List<AttendanceSession> _allSessions = [];
  final Map<String, bool> _presentByUserId = {};

  late TabController _tabController;
  late ValueNotifier<int> _presentCountNotifier;

  static const _grad = LinearGradient(
    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const _bgGrad = LinearGradient(
    colors: [Color(0xFFF8F9FC), Color(0xFFE8ECF5)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  bool get isDark => Theme.of(context).brightness == Brightness.dark;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _presentCountNotifier = ValueNotifier<int>(0);
    _initData();
  }

  Future<void> _initData() async {
    await ClassService().ensureTeacherMembership(widget.classroom.id);
    _loadForDate(_selectedDate);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _presentCountNotifier.dispose();
    super.dispose();
  }

  Future<void> _loadForDate(DateTime date) async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _selectedDate = date;
      _sessionId = null;
    });

    try {
      final students = await _svc.getClassStudents(widget.classroom.id);

      final sessionId = await _svc.getSessionByDate(
        classroomId: widget.classroom.id,
        date: date,
      );

      Map<String, bool> existing = {};
      if (sessionId != null) {
        existing = await _svc.getSessionAttendance(sessionId);
      }

      final summary = await _svc.getClassAttendanceSummary(widget.classroom.id);

      if (mounted) {
        setState(() {
          _students = students;
          _sessionId = sessionId;
          _summary = summary;
          _presentByUserId.clear();
          int pCount = 0;
          for (final s in students) {
            final isPres = existing[s.userId] ?? false;
            _presentByUserId[s.userId] = isPres;
            if (isPres) pCount++;
          }
          _presentCountNotifier.value = pCount;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load: $e')));
      }
    }
    await _loadAllSessions();
  }

  Future<void> _loadAllSessions() async {
    try {
      final sessions = await _svc.getAllSessions(widget.classroom.id);
      if (mounted) setState(() => _allSessions = sessions);
    } catch (_) {}
  }

  Future<void> _pickDate() async {
    HapticFeedback.selectionClick();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() => _selectedDate = picked);
    await _loadForDate(picked);
  }

  AttendanceStudentSummary? _summaryFor(String userId) {
    for (final s in _summary) {
      if (s.userId == userId) return s;
    }
    return null;
  }

  Future<void> _save() async {
    HapticFeedback.mediumImpact();
    setState(() => _saving = true);
    try {
      if (_sessionId == null) {
        _sessionId = await _svc.upsertSession(
          classroomId: widget.classroom.id,
          date: _selectedDate,
        );
      }
      await _svc.saveSessionAttendance(
        sessionId: _sessionId!,
        students: _students,
        presentByUserId: _presentByUserId,
      );
      final summary = await _svc.getClassAttendanceSummary(widget.classroom.id);
      await _loadAllSessions();
      if (mounted) setState(() => _summary = summary);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Attendance saved'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        String diagMsg = 'Diagnostics:\n';
        try {
          final client = Supabase.instance.client;
          final user = client.auth.currentUser;
          diagMsg += 'User: ${user?.email} (ID: ${user?.id})\n';

          final clsResp = await client
              .from('classrooms')
              .select('owneremail')
              .eq('id', widget.classroom.id)
              .maybeSingle();
          diagMsg += 'Class Owner in DB: ${clsResp?['owneremail']}\n';
          diagMsg += 'Class Owner in Widget: ${widget.classroom.ownerEmail}\n';

          final memberResp = await client
              .from('classroom_members')
              .select('role')
              .eq('classroom_id', widget.classroom.id)
              .eq('user_id', user?.id ?? '')
              .maybeSingle();
          diagMsg += 'User Role in Class Members: ${memberResp?['role']}\n';
        } catch (diagError) {
          diagMsg += 'Diagnostics failed: $diagError\n';
        }

        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Failed to Save'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Error: $e',
                    style: const TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(),
                  Text(
                    diagMsg,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteSession(AttendanceSession session) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Session?'),
        content: Text(
          'Remove class on ${session.dateLabel}?\nAll attendance records for this day will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await _svc.deleteSession(session.id);
      await _loadAllSessions();
      await _svc.getClassAttendanceSummary(widget.classroom.id).then((s) {
        if (mounted) setState(() => _summary = s);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('🗑️ Session ${session.dateLabel} deleted'),
            backgroundColor: Colors.red.shade600,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
      }
    }
  }

  Future<void> _downloadPdf() async {
    HapticFeedback.mediumImpact();
    setState(() => _pdfLoading = true);
    try {
      final students = await _svc.getClassStudents(widget.classroom.id);
      final sessions = await _svc.getAllSessions(widget.classroom.id);
      final entries = await _svc.getAllAttendanceEntries(widget.classroom.id);
      final summary = await _svc.getClassAttendanceSummary(widget.classroom.id);

      final path = await AttendancePdfService.generateAndDownload(
        classroomName: widget.classroom.name,
        classCode: widget.classroom.classCode,
        students: students,
        sessions: sessions,
        entries: entries,
        summaries: summary,
      );
      if (mounted && path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              path == 'Downloads'
                  ? '✅ PDF generated successfully'
                  : '✅ PDF saved: ${path.split("/").last}',
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('PDF error: $e')));
      }
    } finally {
      if (mounted) setState(() => _pdfLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: isDark ? Colors.black : Colors.transparent,
      body: Container(
        decoration: isDark
            ? const BoxDecoration(color: Colors.black)
            : const BoxDecoration(gradient: _bgGrad),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildTabBar(),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [_buildMarkTab(), _buildSessionsTab()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: _grad,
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
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.pop(context),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Attendance',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.classroom.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          _pdfLoading
              ? const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _downloadPdf,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          gradient: _grad,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: isDark
            ? Colors.grey.shade400
            : Colors.grey.shade600,
        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        padding: const EdgeInsets.all(4),
        tabs: [
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.how_to_reg_rounded, size: 16),
                SizedBox(width: 6),
                Text('Mark Attendance'),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_month_rounded, size: 16),
                const SizedBox(width: 6),
                const Text('Sessions'),
                if (_allSessions.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade600,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${_allSessions.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkTab() {
    final dateLabel = _dateFmt.format(
      DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day),
    );

    return Column(
      children: [
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? Colors.grey.shade900 : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.grey.shade100,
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
                    color: const Color(0xFF667eea).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.how_to_reg_rounded,
                    color: Color(0xFF667eea),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Marked present',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white70 : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      ValueListenableBuilder<int>(
                        valueListenable: _presentCountNotifier,
                        builder: (context, count, _) {
                          return Text(
                            '$count / ${_students.length}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: _loading ? null : _pickDate,
                  icon: const Icon(Icons.event, size: 16),
                  label: Text(dateLabel),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF667eea),
                    backgroundColor: const Color(0xFF667eea).withOpacity(0.1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: (_loading || _saving) ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF667eea),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  icon: _saving
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save, size: 16),
                  label: const Text(
                    'Save',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _students.isEmpty
              ? Center(
                  child: Text(
                    'No students enrolled yet',
                    style: TextStyle(
                      color: isDark ? Colors.white54 : Colors.grey.shade600,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: _students.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final s = _students[index];
                    final present = _presentByUserId[s.userId] ?? false;
                    final sum = _summaryFor(s.userId);

                    return StudentRowWidget(
                      student: s,
                      initialPresent: present,
                      summary: sum,
                      isDark: isDark,
                      onChanged: (v) {
                        _presentByUserId[s.userId] = v;
                        if (v) {
                          _presentCountNotifier.value++;
                        } else {
                          _presentCountNotifier.value--;
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildSessionsTab() {
    return Column(
      children: [
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: _grad,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '${_allSessions.length} class day${_allSessions.length == 1 ? '' : 's'} recorded',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: _allSessions.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.event_busy_rounded,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No sessions recorded yet',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Go to "Mark Attendance" and pick a date\nto record a class session.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: _allSessions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final s = _allSessions[_allSessions.length - 1 - index];
                    final dayNum = _allSessions.length - index;

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              gradient: _grad,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                'C$dayNum',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.dateLabel,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _weekdayName(s.date),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          TextButton(
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              _tabController.animateTo(0);
                              _loadForDate(s.date);
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF667eea),
                              backgroundColor: const Color(
                                0xFF667eea,
                              ).withOpacity(0.08),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            child: const Text(
                              'View',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'Delete session',
                            onPressed: () => _deleteSession(s),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.red.shade400,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _weekdayName(DateTime d) {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return days[d.weekday - 1];
  }
}

class StudentRowWidget extends StatefulWidget {
  final AttendanceStudentRow student;
  final bool initialPresent;
  final AttendanceStudentSummary? summary;
  final ValueChanged<bool> onChanged;
  final bool isDark;

  const StudentRowWidget({
    super.key,
    required this.student,
    required this.initialPresent,
    required this.summary,
    required this.onChanged,
    required this.isDark,
  });

  @override
  State<StudentRowWidget> createState() => _StudentRowWidgetState();
}

class _StudentRowWidgetState extends State<StudentRowWidget> {
  late bool _present;

  @override
  void initState() {
    super.initState();
    _present = widget.initialPresent;
  }

  @override
  void didUpdateWidget(StudentRowWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialPresent != widget.initialPresent) {
      _present = widget.initialPresent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final percent = widget.summary?.presentPercent ?? 0.0;
    final totalPresent = widget.summary?.totalPresent ?? 0;
    final totalClasses = widget.summary?.totalClasses ?? 0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: widget.isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.isDark ? Colors.white10 : Colors.grey.shade200,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF11998e).withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                (s.email != null && s.email!.isNotEmpty)
                    ? s.email![0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: Color(0xFF11998e),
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
                  s.studentId.isNotEmpty ? s.studentId : 'No Roll Number',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: widget.isDark
                        ? widget.isDark
                              ? Colors.white
                              : Colors.black
                        : Colors.black,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  s.email ?? 'Student',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: widget.isDark
                        ? Colors.white70
                        : Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Present: $totalPresent/$totalClasses • ${percent.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 11,
                    color: widget.isDark
                        ? Colors.white54
                        : Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: _present,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              setState(() {
                _present = v;
              });
              widget.onChanged(v);
            },
            activeColor: const Color(0xFF38ef7d),
          ),
        ],
      ),
    );
  }
}
