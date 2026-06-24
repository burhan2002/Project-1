import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/homework.dart';
import '../../services/submission_service.dart';
import '../../services/class_service.dart';
import '../../services/app_notification_service.dart';
import '../../models/submission.dart';

class SubmissionPage extends StatefulWidget {
  final Homework homework;
  final String studentEmail;
  final String userId;

  const SubmissionPage({
    super.key,
    required this.homework,
    required this.studentEmail,
    required this.userId,
  });

  @override
  State<SubmissionPage> createState() => _SubmissionPageState();
}

class _SubmissionPageState extends State<SubmissionPage> {
  bool get isDark => Theme.of(context).brightness == Brightness.dark;
  final _codeCtrl = TextEditingController();

  String? _documentPath;

  String? _documentFileName;
  bool _isUploading = false;
  final _service = SubmissionService();
  bool _isCodeSubmission = true;
  bool _isSubmitting = false;
  final _classService = ClassService();
  final _notificationService = AppNotificationService();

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
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final sub = await _service.get(widget.homework.id, widget.userId);
    if (sub != null) {
      if (sub.code != null && sub.code!.isNotEmpty) {
        _isCodeSubmission = true;
        _codeCtrl.text = sub.code!;
      } else if (sub.document != null && sub.document!.isNotEmpty) {
        _isCodeSubmission = false;
        _documentPath = sub.document;

        final uri = Uri.tryParse(sub.document!);
        _documentFileName = uri?.pathSegments.lastWhere(
          (s) => s.isNotEmpty,
          orElse: () => 'Uploaded document',
        );
      }
    }
    if (mounted) setState(() {});
  }

  bool get _isDeadlinePassed =>
      widget.homework.deadline != null &&
      widget.homework.deadline!.isBefore(DateTime.now());

  Future<void> _submit() async {
    if (_isDeadlinePassed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            '⏰ Deadline has passed. You can no longer submit this assignment.',
          ),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_isCodeSubmission && _codeCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Please enter your code before submitting'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (!_isCodeSubmission && _documentPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('❌ Please upload a document before submitting'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final submission = Submission(
      id: const Uuid().v4(),
      homeworkId: widget.homework.id,
      userId: widget.userId,
      studentEmail: widget.studentEmail.trim().toLowerCase(),
      code: _isCodeSubmission ? _codeCtrl.text : null,

      document: !_isCodeSubmission ? _documentPath : null,
    );

    try {
      await _service.add(submission);

      try {
        final teacherId = await _classService.getTeacherUserId(
          widget.homework.classId,
        );
        if (teacherId != null) {
          await _notificationService.sendNotification(
            recipientUserId: teacherId,
            type: 'submission',
            title: 'New Submission: ${widget.homework.title}',
            body: '${widget.studentEmail} has submitted their homework.',
            classroomId: widget.homework.classId,
            data: {
              'homework_id': widget.homework.id,
              'submission_id': submission.id,
            },
          );
        }
      } catch (notiError) {
        debugPrint('Failed to notify teacher: $notiError');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Submission error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    if (mounted) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Homework Submitted Successfully'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) Navigator.pop(context, true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: isDark
          ? const BoxDecoration(color: Colors.black)
          : const BoxDecoration(gradient: _backgroundGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new,
              color: isDark ? Colors.white : Colors.black87,
            ),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            "Submit Homework",
            style: TextStyle(
              color: isDark ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: _primaryGradient,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF764ba2).withOpacity(0.2),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.homework.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.homework.description,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_isDeadlinePassed) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.red.shade300),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_clock,
                          color: Colors.red.shade700,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Deadline has passed. Submission is no longer allowed.',
                            style: TextStyle(
                              color: Colors.red.shade800,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Submission Type",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withOpacity(0.05)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? Colors.white24 : Colors.grey.shade300,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isCodeSubmission = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _isCodeSubmission
                                  ? const Color(0xFF667eea)
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(11),
                                bottomLeft: Radius.circular(11),
                              ),
                            ),
                            child: Text(
                              'Submit Code/Text',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: _isCodeSubmission
                                    ? Colors.white
                                    : (isDark
                                          ? Colors.white60
                                          : Colors.black87),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _isCodeSubmission = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: !_isCodeSubmission
                                  ? const Color(0xFF667eea)
                                  : Colors.transparent,
                              borderRadius: const BorderRadius.only(
                                topRight: Radius.circular(11),
                                bottomRight: Radius.circular(11),
                              ),
                            ),
                            child: Text(
                              'Upload Document',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: !_isCodeSubmission
                                    ? Colors.white
                                    : (isDark
                                          ? Colors.white60
                                          : Colors.black87),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (_isCodeSubmission) ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Your Code or Text",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 300,
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade700),
                    ),
                    child: TextField(
                      controller: _codeCtrl,
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontFamily: 'monospace',
                        fontSize: 14,
                      ),
                      keyboardType: TextInputType.multiline,
                      maxLines: null,
                      expands: true,
                      decoration: const InputDecoration(
                        hintText: "Write your code or text here...",
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.all(12),
                      ),
                    ),
                  ),
                ] else ...[
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Upload Document",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.white.withOpacity(0.05)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _documentPath != null
                            ? Colors.green.shade300
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _documentPath != null
                                  ? Icons.check_circle
                                  : Icons.upload_file,
                              color: _documentPath != null
                                  ? Colors.green
                                  : Colors.grey,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _isUploading
                                    ? 'Uploading to cloud...'
                                    : _documentFileName ?? 'No file selected',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: _documentPath != null
                                      ? Colors.green
                                      : (isDark
                                            ? Colors.white54
                                            : Colors.grey.shade600),
                                  fontWeight: _documentPath != null
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_isUploading) ...[
                          const SizedBox(height: 10),
                          const LinearProgressIndicator(),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: _isUploading
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.attach_file, size: 18),
                                label: Text(
                                  _isUploading ? 'Uploading...' : 'Choose File',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF667eea),
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: _isUploading
                                    ? null
                                    : () async {
                                        if (!kIsWeb && Platform.isAndroid) {
                                          bool granted = false;
                                          bool isAndroid13Plus = false;
                                          try {
                                            const ch = MethodChannel(
                                              'flutter/system',
                                            );
                                            final sdk = await ch
                                                .invokeMethod<int>(
                                                  'getAndroidSdkInt',
                                                );
                                            isAndroid13Plus = (sdk ?? 33) >= 33;
                                          } catch (_) {
                                            isAndroid13Plus = true;
                                          }
                                          if (isAndroid13Plus) {
                                            final photos = await Permission
                                                .photos
                                                .request();
                                            final videos = await Permission
                                                .videos
                                                .request();
                                            final audio = await Permission.audio
                                                .request();
                                            granted =
                                                photos.isGranted ||
                                                videos.isGranted ||
                                                audio.isGranted;
                                          } else {
                                            final status = await Permission
                                                .storage
                                                .request();
                                            granted = status.isGranted;
                                          }
                                          if (!granted) {
                                            if (mounted) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: const Text(
                                                    'Storage permission denied.',
                                                  ),
                                                  action: SnackBarAction(
                                                    label: 'Settings',
                                                    onPressed: openAppSettings,
                                                  ),
                                                ),
                                              );
                                            }
                                            return;
                                          }
                                        }

                                        final result = await FilePicker.platform
                                            .pickFiles(
                                              type: FileType.any,
                                              withData: kIsWeb,
                                            );
                                        if (result == null ||
                                            result.files.isEmpty)
                                          return;
                                        final file = result.files.single;

                                        setState(() => _isUploading = true);

                                        try {
                                          late Uint8List bytes;
                                          if (kIsWeb) {
                                            if (file.bytes == null)
                                              throw Exception(
                                                'No file bytes on web',
                                              );
                                            bytes = file.bytes!;
                                          } else {
                                            if (file.path == null)
                                              throw Exception('No file path');
                                            bytes = await File(
                                              file.path!,
                                            ).readAsBytes();
                                          }

                                          final fileName =
                                              '${widget.userId}_${DateTime.now().millisecondsSinceEpoch}_${file.name}';
                                          final storagePath =
                                              'student_submissions/$fileName';

                                          await Supabase.instance.client.storage
                                              .from('submissions')
                                              .uploadBinary(
                                                storagePath,
                                                bytes,
                                                fileOptions: const FileOptions(
                                                  upsert: true,
                                                ),
                                              );

                                          final publicUrl = Supabase
                                              .instance
                                              .client
                                              .storage
                                              .from('submissions')
                                              .getPublicUrl(storagePath);

                                          setState(() {
                                            _documentPath = publicUrl;
                                            _documentFileName = file.name;
                                            _isUploading = false;
                                          });

                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  '✅ File uploaded successfully!',
                                                ),
                                                backgroundColor: Colors.green,
                                                behavior:
                                                    SnackBarBehavior.floating,
                                                duration: Duration(seconds: 2),
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          setState(() => _isUploading = false);
                                          if (mounted) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  '❌ Upload failed: $e',
                                                ),
                                                backgroundColor: Colors.red,
                                                behavior:
                                                    SnackBarBehavior.floating,
                                              ),
                                            );
                                          }
                                        }
                                      },
                              ),
                            ),

                            if (_documentPath != null) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Preview uploaded document',
                                icon: const Icon(
                                  Icons.open_in_browser,
                                  color: Color(0xFF667eea),
                                ),
                                onPressed: () async {
                                  final uri = Uri.parse(_documentPath!);
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  }
                                },
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed:
                        (_isDeadlinePassed || _isUploading || _isSubmitting)
                        ? null
                        : _submit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            _isDeadlinePassed ? Icons.lock_clock : Icons.send,
                            color: Colors.white,
                          ),
                    label: Text(
                      _isSubmitting ? 'Submitting...' : 'Submit Homework',
                      style: const TextStyle(fontSize: 16),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF667eea),
                      foregroundColor: Colors.white,
                      disabledForegroundColor: Colors.white70,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
