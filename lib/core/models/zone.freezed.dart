// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'zone.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Zone _$ZoneFromJson(Map<String, dynamic> json) {
  return _Zone.fromJson(json);
}

/// @nodoc
mixin _$Zone {
  String get zoneId => throw _privateConstructorUsedError;
  String get section => throw _privateConstructorUsedError;
  String get assignedTeacherId => throw _privateConstructorUsedError;
  int get periodNo => throw _privateConstructorUsedError;
  String get dayOfWeek => throw _privateConstructorUsedError;
  String get startTime => throw _privateConstructorUsedError;
  String get endTime => throw _privateConstructorUsedError;
  List<String> get studentWhitelist => throw _privateConstructorUsedError;
  List<String> get backupTeacherOrder => throw _privateConstructorUsedError;
  String? get department => throw _privateConstructorUsedError;
  String? get year => throw _privateConstructorUsedError;
  String? get subject => throw _privateConstructorUsedError;
  String? get teacherName => throw _privateConstructorUsedError;
  String? get semester => throw _privateConstructorUsedError;
  bool get enabled => throw _privateConstructorUsedError;

  /// Serializes this Zone to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Zone
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ZoneCopyWith<Zone> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ZoneCopyWith<$Res> {
  factory $ZoneCopyWith(Zone value, $Res Function(Zone) then) =
      _$ZoneCopyWithImpl<$Res, Zone>;
  @useResult
  $Res call({
    String zoneId,
    String section,
    String assignedTeacherId,
    int periodNo,
    String dayOfWeek,
    String startTime,
    String endTime,
    List<String> studentWhitelist,
    List<String> backupTeacherOrder,
    String? department,
    String? year,
    String? subject,
    String? teacherName,
    String? semester,
    bool enabled,
  });
}

/// @nodoc
class _$ZoneCopyWithImpl<$Res, $Val extends Zone>
    implements $ZoneCopyWith<$Res> {
  _$ZoneCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Zone
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? zoneId = null,
    Object? section = null,
    Object? assignedTeacherId = null,
    Object? periodNo = null,
    Object? dayOfWeek = null,
    Object? startTime = null,
    Object? endTime = null,
    Object? studentWhitelist = null,
    Object? backupTeacherOrder = null,
    Object? department = freezed,
    Object? year = freezed,
    Object? subject = freezed,
    Object? teacherName = freezed,
    Object? semester = freezed,
    Object? enabled = null,
  }) {
    return _then(
      _value.copyWith(
            zoneId: null == zoneId
                ? _value.zoneId
                : zoneId // ignore: cast_nullable_to_non_nullable
                      as String,
            section: null == section
                ? _value.section
                : section // ignore: cast_nullable_to_non_nullable
                      as String,
            assignedTeacherId: null == assignedTeacherId
                ? _value.assignedTeacherId
                : assignedTeacherId // ignore: cast_nullable_to_non_nullable
                      as String,
            periodNo: null == periodNo
                ? _value.periodNo
                : periodNo // ignore: cast_nullable_to_non_nullable
                      as int,
            dayOfWeek: null == dayOfWeek
                ? _value.dayOfWeek
                : dayOfWeek // ignore: cast_nullable_to_non_nullable
                      as String,
            startTime: null == startTime
                ? _value.startTime
                : startTime // ignore: cast_nullable_to_non_nullable
                      as String,
            endTime: null == endTime
                ? _value.endTime
                : endTime // ignore: cast_nullable_to_non_nullable
                      as String,
            studentWhitelist: null == studentWhitelist
                ? _value.studentWhitelist
                : studentWhitelist // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            backupTeacherOrder: null == backupTeacherOrder
                ? _value.backupTeacherOrder
                : backupTeacherOrder // ignore: cast_nullable_to_non_nullable
                      as List<String>,
            department: freezed == department
                ? _value.department
                : department // ignore: cast_nullable_to_non_nullable
                      as String?,
            year: freezed == year
                ? _value.year
                : year // ignore: cast_nullable_to_non_nullable
                      as String?,
            subject: freezed == subject
                ? _value.subject
                : subject // ignore: cast_nullable_to_non_nullable
                      as String?,
            teacherName: freezed == teacherName
                ? _value.teacherName
                : teacherName // ignore: cast_nullable_to_non_nullable
                      as String?,
            semester: freezed == semester
                ? _value.semester
                : semester // ignore: cast_nullable_to_non_nullable
                      as String?,
            enabled: null == enabled
                ? _value.enabled
                : enabled // ignore: cast_nullable_to_non_nullable
                      as bool,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ZoneImplCopyWith<$Res> implements $ZoneCopyWith<$Res> {
  factory _$$ZoneImplCopyWith(
    _$ZoneImpl value,
    $Res Function(_$ZoneImpl) then,
  ) = __$$ZoneImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String zoneId,
    String section,
    String assignedTeacherId,
    int periodNo,
    String dayOfWeek,
    String startTime,
    String endTime,
    List<String> studentWhitelist,
    List<String> backupTeacherOrder,
    String? department,
    String? year,
    String? subject,
    String? teacherName,
    String? semester,
    bool enabled,
  });
}

/// @nodoc
class __$$ZoneImplCopyWithImpl<$Res>
    extends _$ZoneCopyWithImpl<$Res, _$ZoneImpl>
    implements _$$ZoneImplCopyWith<$Res> {
  __$$ZoneImplCopyWithImpl(_$ZoneImpl _value, $Res Function(_$ZoneImpl) _then)
    : super(_value, _then);

  /// Create a copy of Zone
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? zoneId = null,
    Object? section = null,
    Object? assignedTeacherId = null,
    Object? periodNo = null,
    Object? dayOfWeek = null,
    Object? startTime = null,
    Object? endTime = null,
    Object? studentWhitelist = null,
    Object? backupTeacherOrder = null,
    Object? department = freezed,
    Object? year = freezed,
    Object? subject = freezed,
    Object? teacherName = freezed,
    Object? semester = freezed,
    Object? enabled = null,
  }) {
    return _then(
      _$ZoneImpl(
        zoneId: null == zoneId
            ? _value.zoneId
            : zoneId // ignore: cast_nullable_to_non_nullable
                  as String,
        section: null == section
            ? _value.section
            : section // ignore: cast_nullable_to_non_nullable
                  as String,
        assignedTeacherId: null == assignedTeacherId
            ? _value.assignedTeacherId
            : assignedTeacherId // ignore: cast_nullable_to_non_nullable
                  as String,
        periodNo: null == periodNo
            ? _value.periodNo
            : periodNo // ignore: cast_nullable_to_non_nullable
                  as int,
        dayOfWeek: null == dayOfWeek
            ? _value.dayOfWeek
            : dayOfWeek // ignore: cast_nullable_to_non_nullable
                  as String,
        startTime: null == startTime
            ? _value.startTime
            : startTime // ignore: cast_nullable_to_non_nullable
                  as String,
        endTime: null == endTime
            ? _value.endTime
            : endTime // ignore: cast_nullable_to_non_nullable
                  as String,
        studentWhitelist: null == studentWhitelist
            ? _value._studentWhitelist
            : studentWhitelist // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        backupTeacherOrder: null == backupTeacherOrder
            ? _value._backupTeacherOrder
            : backupTeacherOrder // ignore: cast_nullable_to_non_nullable
                  as List<String>,
        department: freezed == department
            ? _value.department
            : department // ignore: cast_nullable_to_non_nullable
                  as String?,
        year: freezed == year
            ? _value.year
            : year // ignore: cast_nullable_to_non_nullable
                  as String?,
        subject: freezed == subject
            ? _value.subject
            : subject // ignore: cast_nullable_to_non_nullable
                  as String?,
        teacherName: freezed == teacherName
            ? _value.teacherName
            : teacherName // ignore: cast_nullable_to_non_nullable
                  as String?,
        semester: freezed == semester
            ? _value.semester
            : semester // ignore: cast_nullable_to_non_nullable
                  as String?,
        enabled: null == enabled
            ? _value.enabled
            : enabled // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ZoneImpl implements _Zone {
  const _$ZoneImpl({
    required this.zoneId,
    required this.section,
    required this.assignedTeacherId,
    required this.periodNo,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required final List<String> studentWhitelist,
    required final List<String> backupTeacherOrder,
    this.department,
    this.year,
    this.subject,
    this.teacherName,
    this.semester,
    this.enabled = true,
  }) : _studentWhitelist = studentWhitelist,
       _backupTeacherOrder = backupTeacherOrder;

  factory _$ZoneImpl.fromJson(Map<String, dynamic> json) =>
      _$$ZoneImplFromJson(json);

  @override
  final String zoneId;
  @override
  final String section;
  @override
  final String assignedTeacherId;
  @override
  final int periodNo;
  @override
  final String dayOfWeek;
  @override
  final String startTime;
  @override
  final String endTime;
  final List<String> _studentWhitelist;
  @override
  List<String> get studentWhitelist {
    if (_studentWhitelist is EqualUnmodifiableListView)
      return _studentWhitelist;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_studentWhitelist);
  }

  final List<String> _backupTeacherOrder;
  @override
  List<String> get backupTeacherOrder {
    if (_backupTeacherOrder is EqualUnmodifiableListView)
      return _backupTeacherOrder;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_backupTeacherOrder);
  }

  @override
  final String? department;
  @override
  final String? year;
  @override
  final String? subject;
  @override
  final String? teacherName;
  @override
  final String? semester;
  @override
  @JsonKey()
  final bool enabled;

  @override
  String toString() {
    return 'Zone(zoneId: $zoneId, section: $section, assignedTeacherId: $assignedTeacherId, periodNo: $periodNo, dayOfWeek: $dayOfWeek, startTime: $startTime, endTime: $endTime, studentWhitelist: $studentWhitelist, backupTeacherOrder: $backupTeacherOrder, department: $department, year: $year, subject: $subject, teacherName: $teacherName, semester: $semester, enabled: $enabled)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ZoneImpl &&
            (identical(other.zoneId, zoneId) || other.zoneId == zoneId) &&
            (identical(other.section, section) || other.section == section) &&
            (identical(other.assignedTeacherId, assignedTeacherId) ||
                other.assignedTeacherId == assignedTeacherId) &&
            (identical(other.periodNo, periodNo) ||
                other.periodNo == periodNo) &&
            (identical(other.dayOfWeek, dayOfWeek) ||
                other.dayOfWeek == dayOfWeek) &&
            (identical(other.startTime, startTime) ||
                other.startTime == startTime) &&
            (identical(other.endTime, endTime) || other.endTime == endTime) &&
            const DeepCollectionEquality().equals(
              other._studentWhitelist,
              _studentWhitelist,
            ) &&
            const DeepCollectionEquality().equals(
              other._backupTeacherOrder,
              _backupTeacherOrder,
            ) &&
            (identical(other.department, department) ||
                other.department == department) &&
            (identical(other.year, year) || other.year == year) &&
            (identical(other.subject, subject) || other.subject == subject) &&
            (identical(other.teacherName, teacherName) ||
                other.teacherName == teacherName) &&
            (identical(other.semester, semester) ||
                other.semester == semester) &&
            (identical(other.enabled, enabled) || other.enabled == enabled));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    zoneId,
    section,
    assignedTeacherId,
    periodNo,
    dayOfWeek,
    startTime,
    endTime,
    const DeepCollectionEquality().hash(_studentWhitelist),
    const DeepCollectionEquality().hash(_backupTeacherOrder),
    department,
    year,
    subject,
    teacherName,
    semester,
    enabled,
  );

  /// Create a copy of Zone
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ZoneImplCopyWith<_$ZoneImpl> get copyWith =>
      __$$ZoneImplCopyWithImpl<_$ZoneImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ZoneImplToJson(this);
  }
}

abstract class _Zone implements Zone {
  const factory _Zone({
    required final String zoneId,
    required final String section,
    required final String assignedTeacherId,
    required final int periodNo,
    required final String dayOfWeek,
    required final String startTime,
    required final String endTime,
    required final List<String> studentWhitelist,
    required final List<String> backupTeacherOrder,
    final String? department,
    final String? year,
    final String? subject,
    final String? teacherName,
    final String? semester,
    final bool enabled,
  }) = _$ZoneImpl;

  factory _Zone.fromJson(Map<String, dynamic> json) = _$ZoneImpl.fromJson;

  @override
  String get zoneId;
  @override
  String get section;
  @override
  String get assignedTeacherId;
  @override
  int get periodNo;
  @override
  String get dayOfWeek;
  @override
  String get startTime;
  @override
  String get endTime;
  @override
  List<String> get studentWhitelist;
  @override
  List<String> get backupTeacherOrder;
  @override
  String? get department;
  @override
  String? get year;
  @override
  String? get subject;
  @override
  String? get teacherName;
  @override
  String? get semester;
  @override
  bool get enabled;

  /// Create a copy of Zone
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ZoneImplCopyWith<_$ZoneImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
