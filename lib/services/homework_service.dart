import '../models/homework.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HomeworkService {
  static const String _table = 'homeworks';
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Homework>> getByClass(String classId) async {
    final data = await _client.from(_table).select().eq('classid', classId);
    final list = data as List<dynamic>;
    return list.map((e) => Homework.fromJson(e)).toList();
  }

  Future<void> add(Homework h) async {
    try {
      await _client.from(_table).upsert(h.toJson());
    } on PostgrestException catch (e) {
      throw Exception('DB error [${e.code}]: ${e.message}');
    }
  }

  Future<void> update(Homework h) async {
    try {
      await _client.from(_table).update(h.toJson()).eq('id', h.id);
    } on PostgrestException catch (e) {
      throw Exception('DB error [${e.code}]: ${e.message}');
    }
  }

  Future<void> delete(String id) async {
    await _client.from(_table).delete().eq('id', id);
  }

  Future<Homework?> getById(String id) async {
    final data = await _client.from(_table).select().eq('id', id).maybeSingle();
    if (data == null) return null;
    return Homework.fromJson(data);
  }
}
