import 'package:freezed_annotation/freezed_annotation.dart';

part 'timetable_entry.freezed.dart';
part 'timetable_entry.g.dart';

@freezed
class TimetableEntry with _$TimetableEntry {
  const factory TimetableEntry({
    required String id,
    required String department,
    required String year,
    required String section,
    required String dayOfWeek,
    required int periodNo,
    required String startTime,
    required String endTime,
    required String subject,
    required String teacherId,
    String? teacherName,
    String? semester,
    String? roomId,
    DateTime? createdAt,
  }) = _TimetableEntry;

  factory TimetableEntry.fromJson(Map<String, dynamic> json) => _$TimetableEntryFromJson(json);
}