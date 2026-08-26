import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';
part 'user.g.dart';

@freezed
class User with _$User {
  const factory User({
    required String uid,
    required String name,
    required String email,
    required String role,
    String? rollNo,
    String? rollNumber,
    String? employeeId,
    String? teacherId,
    String? adminId,
    String? department,
    String? year,
    String? section,
    String? deviceId,
    String? phone,
    String? profileImage,
    @Default('active') String status,
    String? semester,
    String? subject,
    String? collegeRole,
    List<String>? assignedSubjects,
    List<String>? assignedSections,
    DateTime? createdAt,
  }) = _User;

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
}