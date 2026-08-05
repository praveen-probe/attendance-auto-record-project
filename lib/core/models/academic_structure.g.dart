// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'academic_structure.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$AcademicYearImpl _$$AcademicYearImplFromJson(Map<String, dynamic> json) =>
    _$AcademicYearImpl(
      id: json['id'] as String,
      label: json['label'] as String,
      value: (json['value'] as num).toInt(),
      department: json['department'] as String?,
      active: json['active'] as bool? ?? true,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$$AcademicYearImplToJson(_$AcademicYearImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'label': instance.label,
      'value': instance.value,
      'department': instance.department,
      'active': instance.active,
      'createdAt': instance.createdAt?.toIso8601String(),
    };

_$SemesterImpl _$$SemesterImplFromJson(Map<String, dynamic> json) =>
    _$SemesterImpl(
      id: json['id'] as String,
      label: json['label'] as String,
      value: (json['value'] as num).toInt(),
      department: json['department'] as String?,
      year: json['year'] as String?,
      active: json['active'] as bool? ?? true,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$$SemesterImplToJson(_$SemesterImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'label': instance.label,
      'value': instance.value,
      'department': instance.department,
      'year': instance.year,
      'active': instance.active,
      'createdAt': instance.createdAt?.toIso8601String(),
    };

_$SectionImpl _$$SectionImplFromJson(Map<String, dynamic> json) =>
    _$SectionImpl(
      id: json['id'] as String,
      label: json['label'] as String,
      department: json['department'] as String?,
      year: json['year'] as String?,
      active: json['active'] as bool? ?? true,
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
    );

Map<String, dynamic> _$$SectionImplToJson(_$SectionImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'label': instance.label,
      'department': instance.department,
      'year': instance.year,
      'active': instance.active,
      'createdAt': instance.createdAt?.toIso8601String(),
    };
