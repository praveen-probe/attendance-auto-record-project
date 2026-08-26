import 'package:freezed_annotation/freezed_annotation.dart';

part 'classroom.freezed.dart';
part 'classroom.g.dart';

@freezed
class Classroom with _$Classroom {
  const factory Classroom({
    required String id,
    required String name,
    required String code,
    String? department,
    String? building,
    String? floor,
    int? capacity,
    @Default(true) bool active,
    DateTime? createdAt,
  }) = _Classroom;

  factory Classroom.fromJson(Map<String, dynamic> json) => _$ClassroomFromJson(json);
}