import '../models/question.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:logger/logger.dart';

class QuestionService {
  static final Logger _logger = Logger();
  static const String _table = 'questions';
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Question>> getByClass(String classId) async {
    final data = await _client.from(_table).select().eq('classid', classId);

    final list = data as List<dynamic>;
    return list.map((e) => Question.fromJson(e)).toList();
  }

  Future<bool> addQuestion(Question question) async {
    try {
      _logger.d('[DEBUG] Attempting to insert question: ${question.toJson()}');
      final response = await _client
          .from(_table)
          .upsert(question.toJson())
          .select();
      _logger.d('[DEBUG] Insert response: $response');

      try {
        _logger.d('[DEBUG] Supabase returned: $response');
      } catch (e) {
        _logger.e('[DEBUG] Could not print response: \\${e.toString()}');
      }
      if (response.isEmpty) {
        _logger.e('[DEBUG] Insert failed: Empty response');
        return false;
      }

      try {
        final classData = await _client
            .from('classrooms')
            .select('owneremail, name')
            .eq('id', question.classId)
            .maybeSingle();

        if (classData != null && classData['owneremail'] != null) {
          final teacherEmail = classData['owneremail'] as String;
          final className = classData['name'] ?? 'Class';

          final userRes = await _client
              .from('app_users')
              .select('id')
              .ilike('email', teacherEmail)
              .maybeSingle();

          if (userRes != null && userRes['id'] != null) {
            await _client.from('app_notifications').insert({
              'recipient_user_id': userRes['id'],
              'type': 'question_reply',
              'title': 'New Question in $className',
              'body': '${question.authorEmail} asked: ${question.question}',
              'classroom_id': question.classId,
              'data': {},
            });
          }
        }
      } catch (e) {
        _logger.e('[DEBUG] Failed to send question notification: $e');
      }

      return true;
    } catch (e) {
      _logger.e('[DEBUG] Insert failed: ${e.toString()}');
      return false;
    }
  }

  Future<void> addReply(String questionId, Reply reply) async {
    _logger.d(
      '[DEBUG] addReply called for questionId: $questionId, reply: ${reply.toJson()}',
    );
    final data = await _client
        .from(_table)
        .select()
        .eq('id', questionId)
        .maybeSingle();

    if (data == null) {
      _logger.w('[DEBUG] No question found for id: $questionId');
      return;
    }

    final question = Question.fromJson(data);
    final updatedReplies = [...question.replies, reply];
    final updatePayload = {
      'replies': updatedReplies.map((r) => r.toJson()).toList(),
    };
    _logger.d(
      '[DEBUG] Updating question $questionId with replies: ${updatePayload['replies']}',
    );
    final response = await _client
        .from(_table)
        .update(updatePayload)
        .eq('id', questionId)
        .select();
    _logger.d('[DEBUG] Supabase update response: $response');
    if (response.isEmpty) {
      _logger.e(
        '[DEBUG] Supabase update failed or returned empty response for questionId: $questionId',
      );
    } else {
      try {
        if (question.authorEmail.isNotEmpty) {
          final authorRes = await _client
              .from('app_users')
              .select('id')
              .ilike('email', question.authorEmail)
              .maybeSingle();
          if (authorRes != null && authorRes['id'] != null) {
            await _client.from('app_notifications').insert({
              'recipient_user_id': authorRes['id'],
              'type': 'question_reply',
              'title': 'New Reply',
              'body': '${reply.authorEmail} replied: ${reply.reply}',
              'classroom_id': question.classId,
              'data': {},
            });
          }
        }
      } catch (e) {
        _logger.e('[DEBUG] Failed to send reply notification: $e');
      }
    }
  }

  Future<void> updateQuestion(Question question) async {
    await _client.from(_table).update(question.toJson()).eq('id', question.id);
    _logger.d('[DEBUG] Updated question: ${question.id}');
  }

  Future<void> deleteQuestion(String questionId) async {
    await _client.from(_table).delete().eq('id', questionId);
  }

  Future<Question?> getById(String id) async {
    final data = await _client.from(_table).select().eq('id', id).maybeSingle();

    if (data == null) return null;
    return Question.fromJson(data);
  }

  Future<void> deleteReply(String questionId, String replyId) async {
    final data = await _client
        .from(_table)
        .select()
        .eq('id', questionId)
        .maybeSingle();

    if (data == null) return;

    final question = Question.fromJson(data);

    final updatedReplies = question.replies
        .where((r) => r.id != replyId)
        .toList();

    await _client
        .from(_table)
        .update({'replies': updatedReplies.map((r) => r.toJson()).toList()})
        .eq('id', questionId);
  }
}
