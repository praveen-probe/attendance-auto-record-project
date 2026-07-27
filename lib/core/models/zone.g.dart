// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'zone.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ZoneImpl _$$ZoneImplFromJson(Map<String, dynamic> json) => _$ZoneImpl(
  zoneId: json['zoneId'] as String,
  section: json['section'] as String,
  assignedTeacherId: json['assignedTeacherId'] as String,
  periodNo: (json['periodNo'] as num).toInt(),
  dayOfWeek: json['dayOfWeek'] as String,
  startTime: json['startTime'] as String,
  endTime: json['endTime'] as String,
  studentWhitelist: (json['studentWhitelist'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  backupTeacherOrder: (json['backupTeacherOrder'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
);

Map<String, dynamic> _$$ZoneImplToJson(_$ZoneImpl instance) =>
    <String, dynamic>{
      'zoneId': instance.zoneId,
      'section': instance.section,
      'assignedTeacherId': instance.assignedTeacherId,
      'periodNo': instance.periodNo,
      'dayOfWeek': instance.dayOfWeek,
      'startTime': instance.startTime,
      'endTime': instance.endTime,
      'studentWhitelist': instance.studentWhitelist,
      'backupTeacherOrder': instance.backupTeacherOrder,
    };
