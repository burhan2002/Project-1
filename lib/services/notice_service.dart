import '../models/notice.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NoticeService {
  static final NoticeService _instance = NoticeService._internal();
  factory NoticeService() => _instance;
  NoticeService._internal();

  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Notice>> getByClass(String classId) async {
    final data = await _client.from('notices').select().eq('classid', classId);
    return (data as List).map((e) => Notice.fromJson(e)).toList();
  }

  Future<void> addNotice(Notice notice) async {
    await _client.from('notices').insert(notice.toJson());
  }

  Future<List<Notice>> getNoticesForUser(String userId) async {
    final data = await _client
        .from('classroom_members')
        .select(
          'classroom_id, classrooms:classroom_id(*), notices:classroom_id(*)',
        )
        .eq('user_id', userId);
    final List<Notice> notices = [];
    for (final row in data as List) {
      if (row['notices'] is List) {
        for (final n in row['notices']) {
          notices.add(Notice.fromJson(n));
        }
      }
    }
    return notices;
  }
}
