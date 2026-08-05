// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'timetable_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

TimetableEntry _$TimetableEntryFromJson(Map<String, dynamic> json) {
  return _TimetableEntry.fromJson(json);
}

/// @nodoc
mixin _$TimetableEntry {
  String get id => throw _privateConstructorUsedError;
  String get department => throw _privateConstructorUsedError;
  String get year => throw _privateConstructorUsedError;
  String get section => throw _privateConstructorUsedError;
  String get dayOfWeek => throw _privateConstructorUsedError;
  int get periodNo => throw _privateConstructorUsedError;
  String get startTime => throw _privateConstructorUsedError;
  String get endTime => throw _privateConstructorUsedError;
  String get subject => throw _privateConstructorUsedError;
  String get teacherId => throw _privateConstructorUsedError;
  String? get teacherName => throw _privateConstructorUsedError;
  String? get semester => throw _privateConstructorUsedError;
  String? get roomId => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;

  /// Serializes this TimetableEntry to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of TimetableEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $TimetableEntryCopyWith<TimetableEntry> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $TimetableEntryCopyWith<$Res> {
  factory $TimetableEntryCopyWith(
    TimetableEntry value,
    $Res Function(TimetableEntry) then,
  ) = _$TimetableEntryCopyWithImpl<$Res, TimetableEntry>;
  @useResult
  $Res call({
    String id,
    String department,
    String year,
    String section,
    String dayOfWeek,
    int periodNo,
    String startTime,
    String endTime,
    String subject,
    String teacherId,
    String? teacherName,
    String? semester,
    String? roomId,
    DateTime? createdAt,
  });
}

/// @nodoc
class _$TimetableEntryCopyWithImpl<$Res, $Val extends TimetableEntry>
    implements $TimetableEntryCopyWith<$Res> {
  _$TimetableEntryCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of TimetableEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? department = null,
    Object? year = null,
    Object? section = null,
    Object? dayOfWeek = null,
    Object? periodNo = null,
    Object? startTime = null,
    Object? endTime = null,
    Object? subject = null,
    Object? teacherId = null,
    Object? teacherName = freezed,
    Object? semester = freezed,
    Object? roomId = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            department: null == department
                ? _value.department
                : department // ignore: cast_nullable_to_non_nullable
                      as String,
            year: null == year
                ? _value.year
                : year // ignore: cast_nullable_to_non_nullable
                      as String,
            section: null == section
                ? _value.section
                : section // ignore: cast_nullable_to_non_nullable
                      as String,
            dayOfWeek: null == dayOfWeek
                ? _value.dayOfWeek
                : dayOfWeek // ignore: cast_nullable_to_non_nullable
                      as String,
            periodNo: null == periodNo
                ? _value.periodNo
                : periodNo // ignore: cast_nullable_to_non_nullable
                      as int,
            startTime: null == startTime
                ? _value.startTime
                : startTime // ignore: cast_nullable_to_non_nullable
                      as String,
            endTime: null == endTime
                ? _value.endTime
                : endTime // ignore: cast_nullable_to_non_nullable
                      as String,
            subject: null == subject
                ? _value.subject
                : subject // ignore: cast_nullable_to_non_nullable
                      as String,
            teacherId: null == teacherId
                ? _value.teacherId
                : teacherId // ignore: cast_nullable_to_non_nullable
                      as String,
            teacherName: freezed == teacherName
                ? _value.teacherName
                : teacherName // ignore: cast_nullable_to_non_nullable
                      as String?,
            semester: freezed == semester
                ? _value.semester
                : semester // ignore: cast_nullable_to_non_nullable
                      as String?,
            roomId: freezed == roomId
                ? _value.roomId
                : roomId // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$TimetableEntryImplCopyWith<$Res>
    implements $TimetableEntryCopyWith<$Res> {
  factory _$$TimetableEntryImplCopyWith(
    _$TimetableEntryImpl value,
    $Res Function(_$TimetableEntryImpl) then,
  ) = __$$TimetableEntryImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String department,
    String year,
    String section,
    String dayOfWeek,
    int periodNo,
    String startTime,
    String endTime,
    String subject,
    String teacherId,
    String? teacherName,
    String? semester,
    String? roomId,
    DateTime? createdAt,
  });
}

/// @nodoc
class __$$TimetableEntryImplCopyWithImpl<$Res>
    extends _$TimetableEntryCopyWithImpl<$Res, _$TimetableEntryImpl>
    implements _$$TimetableEntryImplCopyWith<$Res> {
  __$$TimetableEntryImplCopyWithImpl(
    _$TimetableEntryImpl _value,
    $Res Function(_$TimetableEntryImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of TimetableEntry
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? department = null,
    Object? year = null,
    Object? section = null,
    Object? dayOfWeek = null,
    Object? periodNo = null,
    Object? startTime = null,
    Object? endTime = null,
    Object? subject = null,
    Object? teacherId = null,
    Object? teacherName = freezed,
    Object? semester = freezed,
    Object? roomId = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(
      _$TimetableEntryImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        department: null == department
            ? _value.department
            : department // ignore: cast_nullable_to_non_nullable
                  as String,
        year: null == year
            ? _value.year
            : year // ignore: cast_nullable_to_non_nullable
                  as String,
        section: null == section
            ? _value.section
            : section // ignore: cast_nullable_to_non_nullable
                  as String,
        dayOfWeek: null == dayOfWeek
            ? _value.dayOfWeek
            : dayOfWeek // ignore: cast_nullable_to_non_nullable
                  as String,
        periodNo: null == periodNo
            ? _value.periodNo
            : periodNo // ignore: cast_nullable_to_non_nullable
                  as int,
        startTime: null == startTime
            ? _value.startTime
            : startTime // ignore: cast_nullable_to_non_nullable
                  as String,
        endTime: null == endTime
            ? _value.endTime
            : endTime // ignore: cast_nullable_to_non_nullable
                  as String,
        subject: null == subject
            ? _value.subject
            : subject // ignore: cast_nullable_to_non_nullable
                  as String,
        teacherId: null == teacherId
            ? _value.teacherId
            : teacherId // ignore: cast_nullable_to_non_nullable
                  as String,
        teacherName: freezed == teacherName
            ? _value.teacherName
            : teacherName // ignore: cast_nullable_to_non_nullable
                  as String?,
        semester: freezed == semester
            ? _value.semester
            : semester // ignore: cast_nullable_to_non_nullable
                  as String?,
        roomId: freezed == roomId
            ? _value.roomId
            : roomId // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$TimetableEntryImpl implements _TimetableEntry {
  const _$TimetableEntryImpl({
    required this.id,
    required this.department,
    required this.year,
    required this.section,
    required this.dayOfWeek,
    required this.periodNo,
    required this.startTime,
    required this.endTime,
    required this.subject,
    required this.teacherId,
    this.teacherName,
    this.semester,
    this.roomId,
    this.createdAt,
  });

  factory _$TimetableEntryImpl.fromJson(Map<String, dynamic> json) =>
      _$$TimetableEntryImplFromJson(json);

  @override
  final String id;
  @override
  final String department;
  @override
  final String year;
  @override
  final String section;
  @override
  final String dayOfWeek;
  @override
  final int periodNo;
  @override
  final String startTime;
  @override
  final String endTime;
  @override
  final String subject;
  @override
  final String teacherId;
  @override
  final String? teacherName;
  @override
  final String? semester;
  @override
  final String? roomId;
  @override
  final DateTime? createdAt;

  @override
  String toString() {
    return 'TimetableEntry(id: $id, department: $department, year: $year, section: $section, dayOfWeek: $dayOfWeek, periodNo: $periodNo, startTime: $startTime, endTime: $endTime, subject: $subject, teacherId: $teacherId, teacherName: $teacherName, semester: $semester, roomId: $roomId, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$TimetableEntryImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.department, department) ||
                other.department == department) &&
            (identical(other.year, year) || other.year == year) &&
            (identical(other.section, section) || other.section == section) &&
            (identical(other.dayOfWeek, dayOfWeek) ||
                other.dayOfWeek == dayOfWeek) &&
            (identical(other.periodNo, periodNo) ||
                other.periodNo == periodNo) &&
            (identical(other.startTime, startTime) ||
                other.startTime == startTime) &&
            (identical(other.endTime, endTime) || other.endTime == endTime) &&
            (identical(other.subject, subject) || other.subject == subject) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId) &&
            (identical(other.teacherName, teacherName) ||
                other.teacherName == teacherName) &&
            (identical(other.semester, semester) ||
                other.semester == semester) &&
            (identical(other.roomId, roomId) || other.roomId == roomId) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    department,
    year,
    section,
    dayOfWeek,
    periodNo,
    startTime,
    endTime,
    subject,
    teacherId,
    teacherName,
    semester,
    roomId,
    createdAt,
  );

  /// Create a copy of TimetableEntry
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$TimetableEntryImplCopyWith<_$TimetableEntryImpl> get copyWith =>
      __$$TimetableEntryImplCopyWithImpl<_$TimetableEntryImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$TimetableEntryImplToJson(this);
  }
}

abstract class _TimetableEntry implements TimetableEntry {
  const factory _TimetableEntry({
    required final String id,
    required final String department,
    required final String year,
    required final String section,
    required final String dayOfWeek,
    required final int periodNo,
    required final String startTime,
    required final String endTime,
    required final String subject,
    required final String teacherId,
    final String? teacherName,
    final String? semester,
    final String? roomId,
    final DateTime? createdAt,
  }) = _$TimetableEntryImpl;

  factory _TimetableEntry.fromJson(Map<String, dynamic> json) =
      _$TimetableEntryImpl.fromJson;

  @override
  String get id;
  @override
  String get department;
  @override
  String get year;
  @override
  String get section;
  @override
  String get dayOfWeek;
  @override
  int get periodNo;
  @override
  String get startTime;
  @override
  String get endTime;
  @override
  String get subject;
  @override
  String get teacherId;
  @override
  String? get teacherName;
  @override
  String? get semester;
  @override
  String? get roomId;
  @override
  DateTime? get createdAt;

  /// Create a copy of TimetableEntry
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$TimetableEntryImplCopyWith<_$TimetableEntryImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
