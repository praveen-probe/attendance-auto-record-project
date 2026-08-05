import 'package:freezed_annotation/freezed_annotation.dart';

part 'zone.freezed.dart';
part 'zone.g.dart';

@freezed
class Zone with _$Zone {
  const factory Zone({
    required String zoneId,
    required String section,
    required String assignedTeacherId,
    required int periodNo,
    required String dayOfWeek,
    required String startTime,
    required String endTime,
    required List<String> studentWhitelist,
    required List<String> backupTeacherOrder,
    String? department,
    String? year,
    String? subject,
    String? teacherName,
    String? semester,
    @Default(true) bool enabled,
  }) = _Zone;

  factory Zone.fromJson(Map<String, dynamic> json) => _$ZoneFromJson(json);
}