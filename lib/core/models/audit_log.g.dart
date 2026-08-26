// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audit_log.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$AuditLogImpl _$$AuditLogImplFromJson(Map<String, dynamic> json) =>
    _$AuditLogImpl(
      id: json['id'] as String,
      action: json['action'] as String,
      actorId: json['actorId'] as String,
      actorName: json['actorName'] as String,
      actorRole: json['actorRole'] as String,
      targetType: json['targetType'] as String,
      targetId: json['targetId'] as String,
      targetName: json['targetName'] as String?,
      details: json['details'] as String?,
      ipAddress: json['ipAddress'] as String?,
      deviceInfo: json['deviceInfo'] as String?,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$$AuditLogImplToJson(_$AuditLogImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'action': instance.action,
      'actorId': instance.actorId,
      'actorName': instance.actorName,
      'actorRole': instance.actorRole,
      'targetType': instance.targetType,
      'targetId': instance.targetId,
      'targetName': instance.targetName,
      'details': instance.details,
      'ipAddress': instance.ipAddress,
      'deviceInfo': instance.deviceInfo,
      'createdAt': instance.createdAt?.toIso8601String(),
    };
