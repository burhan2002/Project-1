import '../models/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MaterialService {
  static const String _table = 'materials';
  static const String _membersTable = 'classroom_members';
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<StudyMaterial>> getMaterials(String classId) async {
    final data = await _client.from(_table).select().eq('classid', classId);
    return (data as List).map((e) => StudyMaterial.fromJson(e)).toList();
  }

  Future<List<StudyMaterial>> getMaterialsForUser(String userId) async {
    final data = await _client
        .from(_membersTable)
        .select(
          'classroom_id, classrooms:classroom_id(*), materials:classroom_id(*)',
        )
        .eq('user_id', userId);
    final List<StudyMaterial> materials = [];
    for (final row in data as List) {
      if (row['materials'] is List) {
        for (final mat in row['materials']) {
          materials.add(StudyMaterial.fromJson(mat));
        }
      }
    }
    return materials;
  }

  Future<void> addMaterial(StudyMaterial material) async {
    await _client.from(_table).upsert(material.toJson());
  }

  Future<void> deleteMaterial(String materialId) async {
    await _client.from(_table).delete().eq('id', materialId);
  }

  Future<void> updateMaterial(StudyMaterial material) async {
    if (material.id == null) {
      throw ArgumentError('Cannot update material: id is null');
    }
    await _client.from(_table).update(material.toJson()).eq('id', material.id!);
  }

  Future<StudyMaterial?> getById(String id) async {
    final data = await _client.from(_table).select().eq('id', id).maybeSingle();
    if (data == null) return null;
    return StudyMaterial.fromJson(data);
  }
}
