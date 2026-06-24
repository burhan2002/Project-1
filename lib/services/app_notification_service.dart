import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import 'system_notification_service.dart';
import 'package:uuid/uuid.dart';

class AppNotificationService {
  final SupabaseClient _client = Supabase.instance.client;
  RealtimeChannel? _notificationChannel;

  String? get _uid => _client.auth.currentUser?.id;

  Future<int> getUnreadCount() async {
    final uid = _uid;
    if (uid == null) return 0;
    final data = await _client
        .from('app_notifications')
        .select('id')
        .eq('recipient_user_id', uid)
        .isFilter('read_at', null);
    return (data as List).length;
  }

  Future<List<AppNotification>> getNotifications({int limit = 50}) async {
    final uid = _uid;
    if (uid == null) return [];

    final data = await _client
        .from('app_notifications')
        .select()
        .eq('recipient_user_id', uid)
        .order('created_at', ascending: false)
        .limit(limit);

    final rows = (data as List).cast<Map<String, dynamic>>();
    return rows.map(AppNotification.fromJson).toList();
  }

  Future<void> markRead(String notificationId) async {
    await _client
        .from('app_notifications')
        .update({'read_at': DateTime.now().toIso8601String()})
        .eq('id', notificationId);
  }

  Future<void> markAllRead() async {
    final uid = _uid;
    if (uid == null) return;
    await _client
        .from('app_notifications')
        .update({'read_at': DateTime.now().toIso8601String()})
        .eq('recipient_user_id', uid)
        .isFilter('read_at', null);
  }

  Future<void> sendNotification({
    required String recipientUserId,
    required String type,
    required String title,
    required String body,
    String? classroomId,
    Map<String, dynamic> data = const {},
  }) async {
    await _client.from('app_notifications').insert({
      'id': const Uuid().v4(),
      'recipient_user_id': recipientUserId,
      'classroom_id': classroomId,
      'type': type,
      'title': title,
      'body': body,
      'data': data,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  void startListening(String userId) {
    stopListening();
    _notificationChannel = _client
        .channel('public:app_notifications:recipient_user_id=eq.$userId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'app_notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'recipient_user_id',
            value: userId,
          ),
          callback: (payload) {
            final newRecord = payload.newRecord;
            final title = newRecord['title'] as String? ?? 'New Notification';
            final body = newRecord['body'] as String? ?? '';

            SystemNotificationService.showNotification(
              id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
              title: title,
              body: body,
            );
          },
        )
        .subscribe();
  }

  void stopListening() {
    _notificationChannel?.unsubscribe();
    _notificationChannel = null;
  }
}
