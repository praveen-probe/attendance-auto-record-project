// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'attendance_log.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$AttendanceLogImpl _$$AttendanceLogImplFromJson(Map<String, dynamic> json) =>
    _$AttendanceLogImpl(
      sessionId: json['sessionId'] as String,
      studentId: json['studentId'] as String,
      status: json['status'] as String,
      firstConnectedAt: DateTime.parse(json['firstConnectedAt'] as String),
      lastSeenAt: json['lastSeenAt'] == null
          ? null
          : DateTime.parse(json['lastSeenAt'] as String),
      totalConnectedMinutes: (json['totalConnectedMinutes'] as num).toInt(),
      longestDisconnectMinutes: (json['longestDisconnectMinutes'] as num?)
          ?.toInt(),
      isOverridden: json['isOverridden'] as bool?,
      overriddenBy: json['overriddenBy'] as String?,
      overrideReason: json['overrideReason'] as String?,
      method: json['method'] as String,
    );

Map<String, dynamic> _$$AttendanceLogImplToJson(_$AttendanceLogImpl instance) =>
    <String, dynamic>{
      'sessionId': instance.sessionId,
      'studentId': instance.studentId,
      'status': instance.status,
      'firstConnectedAt': instance.firstConnectedAt.toIso8601String(),
      'lastSeenAt': instance.lastSeenAt?.toIso8601String(),
      'totalConnectedMinutes': instance.totalConnectedMinutes,
      'longestDisconnectMinutes': instance.longestDisconnectMinutes,
      'isOverridden': instance.isOverridden,
      'overriddenBy': instance.overriddenBy,
      'overrideReason': instance.overrideReason,
      'method': instance.method,
    };
