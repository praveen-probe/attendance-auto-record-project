// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$SessionImpl _$$SessionImplFromJson(Map<String, dynamic> json) =>
    _$SessionImpl(
      sessionId: json['sessionId'] as String,
      zoneId: json['zoneId'] as String,
      date: json['date'] as String,
      status: json['status'] as String,
      startedAt: DateTime.parse(json['startedAt'] as String),
      endedAt: json['endedAt'] == null
          ? null
          : DateTime.parse(json['endedAt'] as String),
      finalizedAt: json['finalizedAt'] == null
          ? null
          : DateTime.parse(json['finalizedAt'] as String),
      presentCount: (json['presentCount'] as num?)?.toInt(),
      absentCount: (json['absentCount'] as num?)?.toInt(),
      odCount: (json['odCount'] as num?)?.toInt(),
      subject: json['subject'] as String?,
      section: json['section'] as String?,
      department: json['department'] as String?,
      teacherId: json['teacherId'] as String?,
    );

Map<String, dynamic> _$$SessionImplToJson(_$SessionImpl instance) =>
    <String, dynamic>{
      'sessionId': instance.sessionId,
      'zoneId': instance.zoneId,
      'date': instance.date,
      'status': instance.status,
      'startedAt': instance.startedAt.toIso8601String(),
      'endedAt': instance.endedAt?.toIso8601String(),
      'finalizedAt': instance.finalizedAt?.toIso8601String(),
      'presentCount': instance.presentCount,
      'absentCount': instance.absentCount,
      'odCount': instance.odCount,
      'subject': instance.subject,
      'section': instance.section,
      'department': instance.department,
      'teacherId': instance.teacherId,
    };
