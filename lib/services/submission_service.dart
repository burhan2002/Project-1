import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/submission.dart';

class SubmissionService {
  static const String _table = 'submissions';
  final SupabaseClient _client = Supabase.instance.client;

  Future<void> add(Submission s) async {
    await _client
        .from(_table)
        .delete()
        .eq('homeworkid', s.homeworkId)
        .eq('userid', s.userId);
    await _client.from(_table).insert(s.toJson());
  }

  Future<Submission?> get(String hwId, String userId) async {
    final data = await _client
        .from(_table)
        .select()
        .eq('homeworkid', hwId)
        .eq('userid', userId)
        .maybeSingle();
    if (data == null) return null;
    return Submission.fromJson(data);
  }

  Future<List<Submission>> getByHomework(String homeworkId) async {
    final data = await _client
        .from(_table)
        .select()
        .eq('homeworkid', homeworkId);
    final list = data as List<dynamic>;
    return list.map((e) => Submission.fromJson(e)).toList();
  }

  Future<List<Submission>> getByUser(String userId) async {
    final data = await _client.from(_table).select().eq('userid', userId);
    final list = data as List<dynamic>;
    return list.map((e) => Submission.fromJson(e)).toList();
  }
}
