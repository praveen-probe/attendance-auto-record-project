// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'classroom.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ClassroomImpl _$$ClassroomImplFromJson(Map<String, dynamic> json) =>
    _$ClassroomImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      code: json['code'] as String,
      department: json['department'] as String?,
      building: json['building'] as String?,
      floor: json['floor'] as String?,
      capacity: (json['capacity'] as num?)?.toInt(),
      active: json['active'] as bool? ?? true,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$$ClassroomImplToJson(_$ClassroomImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'code': instance.code,
      'department': instance.department,
      'building': instance.building,
      'floor': instance.floor,
      'capacity': instance.capacity,
      'active': instance.active,
      'createdAt': instance.createdAt?.toIso8601String(),
    };
