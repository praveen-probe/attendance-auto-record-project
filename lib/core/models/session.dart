import 'package:freezed_annotation/freezed_annotation.dart';

part 'session.freezed.dart';
part 'session.g.dart';

@freezed
class Session with _$Session {
  const factory Session({
    required String sessionId,
    required String zoneId,
    required String date,
    required String status,
    required DateTime startedAt,
    DateTime? endedAt,
    DateTime? finalizedAt,
    int? presentCount,
    int? absentCount,
    int? odCount,
    String? subject,
    String? section,
    String? department,
    String? teacherId,
  }) = _Session;

  factory Session.fromJson(Map<String, dynamic> json) => _$SessionFromJson(json);
}