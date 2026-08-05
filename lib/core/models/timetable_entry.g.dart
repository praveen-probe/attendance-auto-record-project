// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'timetable_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TimetableEntryImpl _$$TimetableEntryImplFromJson(Map<String, dynamic> json) =>
    _$TimetableEntryImpl(
      id: json['id'] as String,
      department: json['department'] as String,
      year: json['year'] as String,
      section: json['section'] as String,
      dayOfWeek: json['dayOfWeek'] as String,
      periodNo: (json['periodNo'] as num).toInt(),
      startTime: json['startTime'] as String,
      endTime: json['endTime'] as String,
      subject: json['subject'] as String,
      teacherId: json['teacherId'] as String,
      teacherName: json['teacherName'] as String?,
      semester: json['semester'] as String?,
      roomId: json['roomId'] as String?,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$$TimetableEntryImplToJson(
  _$TimetableEntryImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'department': instance.department,
  'year': instance.year,
  'section': instance.section,
  'dayOfWeek': instance.dayOfWeek,
  'periodNo': instance.periodNo,
  'startTime': instance.startTime,
  'endTime': instance.endTime,
  'subject': instance.subject,
  'teacherId': instance.teacherId,
  'teacherName': instance.teacherName,
  'semester': instance.semester,
  'roomId': instance.roomId,
  'createdAt': instance.createdAt?.toIso8601String(),
};
