import 'package:freezed_annotation/freezed_annotation.dart';

part 'academic_structure.freezed.dart';
part 'academic_structure.g.dart';

@freezed
class AcademicYear with _$AcademicYear {
  const factory AcademicYear({
    required String id,
    required String label,
    required int value,
    String? department,
    @Default(true) bool active,
    DateTime? createdAt,
  }) = _AcademicYear;

  factory AcademicYear.fromJson(Map<String, dynamic> json) => _$AcademicYearFromJson(json);
}

@freezed
class Semester with _$Semester {
  const factory Semester({
    required String id,
    required String label,
    required int value,
    String? department,
    String? year,
    @Default(true) bool active,
    DateTime? createdAt,
  }) = _Semester;

  factory Semester.fromJson(Map<String, dynamic> json) => _$SemesterFromJson(json);
}

@freezed
class Section with _$Section {
  const factory Section({
    required String id,
    required String label,
    String? department,
    String? year,
    @Default(true) bool active,
    DateTime? createdAt,
  }) = _Section;

  factory Section.fromJson(Map<String, dynamic> json) => _$SectionFromJson(json);
}