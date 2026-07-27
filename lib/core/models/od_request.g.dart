// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'od_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ODRequestImpl _$$ODRequestImplFromJson(Map<String, dynamic> json) =>
    _$ODRequestImpl(
      requestId: json['requestId'] as String,
      studentId: json['studentId'] as String,
      type: json['type'] as String,
      sessionId: json['sessionId'] as String?,
      reason: json['reason'] as String,
      description: json['description'] as String,
      status: json['status'] as String,
      approvedBy: json['approvedBy'] as String?,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );

Map<String, dynamic> _$$ODRequestImplToJson(_$ODRequestImpl instance) =>
    <String, dynamic>{
      'requestId': instance.requestId,
      'studentId': instance.studentId,
      'type': instance.type,
      'sessionId': instance.sessionId,
      'reason': instance.reason,
      'description': instance.description,
      'status': instance.status,
      'approvedBy': instance.approvedBy,
      'timestamp': instance.timestamp.toIso8601String(),
    };
