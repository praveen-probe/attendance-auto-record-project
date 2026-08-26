// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$UserImpl _$$UserImplFromJson(Map<String, dynamic> json) => _$UserImpl(
  uid: json['uid'] as String,
  name: json['name'] as String,
  email: json['email'] as String,
  role: json['role'] as String,
  rollNo: json['rollNo'] as String?,
  rollNumber: json['rollNumber'] as String?,
  employeeId: json['employeeId'] as String?,
  teacherId: json['teacherId'] as String?,
  adminId: json['adminId'] as String?,
  department: json['department'] as String?,
  year: json['year'] as String?,
  section: json['section'] as String?,
  deviceId: json['deviceId'] as String?,
  phone: json['phone'] as String?,
  profileImage: json['profileImage'] as String?,
  status: json['status'] as String? ?? 'active',
  semester: json['semester'] as String?,
  subject: json['subject'] as String?,
  collegeRole: json['collegeRole'] as String?,
  assignedSubjects: (json['assignedSubjects'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  assignedSections: (json['assignedSections'] as List<dynamic>?)
      ?.map((e) => e as String)
      .toList(),
  createdAt: json['createdAt'] == null
      ? null
      : DateTime.parse(json['createdAt'] as String),
);

Map<String, dynamic> _$$UserImplToJson(_$UserImpl instance) =>
    <String, dynamic>{
      'uid': instance.uid,
      'name': instance.name,
      'email': instance.email,
      'role': instance.role,
      'rollNo': instance.rollNo,
      'rollNumber': instance.rollNumber,
      'employeeId': instance.employeeId,
      'teacherId': instance.teacherId,
      'adminId': instance.adminId,
      'department': instance.department,
      'year': instance.year,
      'section': instance.section,
      'deviceId': instance.deviceId,
      'phone': instance.phone,
      'profileImage': instance.profileImage,
      'status': instance.status,
      'semester': instance.semester,
      'subject': instance.subject,
      'collegeRole': instance.collegeRole,
      'assignedSubjects': instance.assignedSubjects,
      'assignedSections': instance.assignedSections,
      'createdAt': instance.createdAt?.toIso8601String(),
    };
