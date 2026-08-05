// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Session _$SessionFromJson(Map<String, dynamic> json) {
  return _Session.fromJson(json);
}

/// @nodoc
mixin _$Session {
  String get sessionId => throw _privateConstructorUsedError;
  String get zoneId => throw _privateConstructorUsedError;
  String get date => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  DateTime get startedAt => throw _privateConstructorUsedError;
  DateTime? get endedAt => throw _privateConstructorUsedError;
  DateTime? get finalizedAt => throw _privateConstructorUsedError;
  int? get presentCount => throw _privateConstructorUsedError;
  int? get absentCount => throw _privateConstructorUsedError;
  int? get odCount => throw _privateConstructorUsedError;
  String? get subject => throw _privateConstructorUsedError;
  String? get section => throw _privateConstructorUsedError;
  String? get department => throw _privateConstructorUsedError;
  String? get teacherId => throw _privateConstructorUsedError;

  /// Serializes this Session to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Session
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $SessionCopyWith<Session> get copyWith => throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $SessionCopyWith<$Res> {
  factory $SessionCopyWith(Session value, $Res Function(Session) then) =
      _$SessionCopyWithImpl<$Res, Session>;
  @useResult
  $Res call({
    String sessionId,
    String zoneId,
    String date,
    String status,
    DateTime startedAt,
    DateTime? endedAt,
    DateTime? finalizedAt,
    int? presentCount,
    int? absentCount,
    int? odCount,
    String? subject,
    String? section,
    String? department,
    String? teacherId,
  });
}

/// @nodoc
class _$SessionCopyWithImpl<$Res, $Val extends Session>
    implements $SessionCopyWith<$Res> {
  _$SessionCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Session
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sessionId = null,
    Object? zoneId = null,
    Object? date = null,
    Object? status = null,
    Object? startedAt = null,
    Object? endedAt = freezed,
    Object? finalizedAt = freezed,
    Object? presentCount = freezed,
    Object? absentCount = freezed,
    Object? odCount = freezed,
    Object? subject = freezed,
    Object? section = freezed,
    Object? department = freezed,
    Object? teacherId = freezed,
  }) {
    return _then(
      _value.copyWith(
            sessionId: null == sessionId
                ? _value.sessionId
                : sessionId // ignore: cast_nullable_to_non_nullable
                      as String,
            zoneId: null == zoneId
                ? _value.zoneId
                : zoneId // ignore: cast_nullable_to_non_nullable
                      as String,
            date: null == date
                ? _value.date
                : date // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            startedAt: null == startedAt
                ? _value.startedAt
                : startedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            endedAt: freezed == endedAt
                ? _value.endedAt
                : endedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            finalizedAt: freezed == finalizedAt
                ? _value.finalizedAt
                : finalizedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            presentCount: freezed == presentCount
                ? _value.presentCount
                : presentCount // ignore: cast_nullable_to_non_nullable
                      as int?,
            absentCount: freezed == absentCount
                ? _value.absentCount
                : absentCount // ignore: cast_nullable_to_non_nullable
                      as int?,
            odCount: freezed == odCount
                ? _value.odCount
                : odCount // ignore: cast_nullable_to_non_nullable
                      as int?,
            subject: freezed == subject
                ? _value.subject
                : subject // ignore: cast_nullable_to_non_nullable
                      as String?,
            section: freezed == section
                ? _value.section
                : section // ignore: cast_nullable_to_non_nullable
                      as String?,
            department: freezed == department
                ? _value.department
                : department // ignore: cast_nullable_to_non_nullable
                      as String?,
            teacherId: freezed == teacherId
                ? _value.teacherId
                : teacherId // ignore: cast_nullable_to_non_nullable
                      as String?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$SessionImplCopyWith<$Res> implements $SessionCopyWith<$Res> {
  factory _$$SessionImplCopyWith(
    _$SessionImpl value,
    $Res Function(_$SessionImpl) then,
  ) = __$$SessionImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String sessionId,
    String zoneId,
    String date,
    String status,
    DateTime startedAt,
    DateTime? endedAt,
    DateTime? finalizedAt,
    int? presentCount,
    int? absentCount,
    int? odCount,
    String? subject,
    String? section,
    String? department,
    String? teacherId,
  });
}

/// @nodoc
class __$$SessionImplCopyWithImpl<$Res>
    extends _$SessionCopyWithImpl<$Res, _$SessionImpl>
    implements _$$SessionImplCopyWith<$Res> {
  __$$SessionImplCopyWithImpl(
    _$SessionImpl _value,
    $Res Function(_$SessionImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Session
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sessionId = null,
    Object? zoneId = null,
    Object? date = null,
    Object? status = null,
    Object? startedAt = null,
    Object? endedAt = freezed,
    Object? finalizedAt = freezed,
    Object? presentCount = freezed,
    Object? absentCount = freezed,
    Object? odCount = freezed,
    Object? subject = freezed,
    Object? section = freezed,
    Object? department = freezed,
    Object? teacherId = freezed,
  }) {
    return _then(
      _$SessionImpl(
        sessionId: null == sessionId
            ? _value.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String,
        zoneId: null == zoneId
            ? _value.zoneId
            : zoneId // ignore: cast_nullable_to_non_nullable
                  as String,
        date: null == date
            ? _value.date
            : date // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        startedAt: null == startedAt
            ? _value.startedAt
            : startedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        endedAt: freezed == endedAt
            ? _value.endedAt
            : endedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        finalizedAt: freezed == finalizedAt
            ? _value.finalizedAt
            : finalizedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        presentCount: freezed == presentCount
            ? _value.presentCount
            : presentCount // ignore: cast_nullable_to_non_nullable
                  as int?,
        absentCount: freezed == absentCount
            ? _value.absentCount
            : absentCount // ignore: cast_nullable_to_non_nullable
                  as int?,
        odCount: freezed == odCount
            ? _value.odCount
            : odCount // ignore: cast_nullable_to_non_nullable
                  as int?,
        subject: freezed == subject
            ? _value.subject
            : subject // ignore: cast_nullable_to_non_nullable
                  as String?,
        section: freezed == section
            ? _value.section
            : section // ignore: cast_nullable_to_non_nullable
                  as String?,
        department: freezed == department
            ? _value.department
            : department // ignore: cast_nullable_to_non_nullable
                  as String?,
        teacherId: freezed == teacherId
            ? _value.teacherId
            : teacherId // ignore: cast_nullable_to_non_nullable
                  as String?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$SessionImpl implements _Session {
  const _$SessionImpl({
    required this.sessionId,
    required this.zoneId,
    required this.date,
    required this.status,
    required this.startedAt,
    this.endedAt,
    this.finalizedAt,
    this.presentCount,
    this.absentCount,
    this.odCount,
    this.subject,
    this.section,
    this.department,
    this.teacherId,
  });

  factory _$SessionImpl.fromJson(Map<String, dynamic> json) =>
      _$$SessionImplFromJson(json);

  @override
  final String sessionId;
  @override
  final String zoneId;
  @override
  final String date;
  @override
  final String status;
  @override
  final DateTime startedAt;
  @override
  final DateTime? endedAt;
  @override
  final DateTime? finalizedAt;
  @override
  final int? presentCount;
  @override
  final int? absentCount;
  @override
  final int? odCount;
  @override
  final String? subject;
  @override
  final String? section;
  @override
  final String? department;
  @override
  final String? teacherId;

  @override
  String toString() {
    return 'Session(sessionId: $sessionId, zoneId: $zoneId, date: $date, status: $status, startedAt: $startedAt, endedAt: $endedAt, finalizedAt: $finalizedAt, presentCount: $presentCount, absentCount: $absentCount, odCount: $odCount, subject: $subject, section: $section, department: $department, teacherId: $teacherId)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$SessionImpl &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.zoneId, zoneId) || other.zoneId == zoneId) &&
            (identical(other.date, date) || other.date == date) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.startedAt, startedAt) ||
                other.startedAt == startedAt) &&
            (identical(other.endedAt, endedAt) || other.endedAt == endedAt) &&
            (identical(other.finalizedAt, finalizedAt) ||
                other.finalizedAt == finalizedAt) &&
            (identical(other.presentCount, presentCount) ||
                other.presentCount == presentCount) &&
            (identical(other.absentCount, absentCount) ||
                other.absentCount == absentCount) &&
            (identical(other.odCount, odCount) || other.odCount == odCount) &&
            (identical(other.subject, subject) || other.subject == subject) &&
            (identical(other.section, section) || other.section == section) &&
            (identical(other.department, department) ||
                other.department == department) &&
            (identical(other.teacherId, teacherId) ||
                other.teacherId == teacherId));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    sessionId,
    zoneId,
    date,
    status,
    startedAt,
    endedAt,
    finalizedAt,
    presentCount,
    absentCount,
    odCount,
    subject,
    section,
    department,
    teacherId,
  );

  /// Create a copy of Session
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$SessionImplCopyWith<_$SessionImpl> get copyWith =>
      __$$SessionImplCopyWithImpl<_$SessionImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$SessionImplToJson(this);
  }
}

abstract class _Session implements Session {
  const factory _Session({
    required final String sessionId,
    required final String zoneId,
    required final String date,
    required final String status,
    required final DateTime startedAt,
    final DateTime? endedAt,
    final DateTime? finalizedAt,
    final int? presentCount,
    final int? absentCount,
    final int? odCount,
    final String? subject,
    final String? section,
    final String? department,
    final String? teacherId,
  }) = _$SessionImpl;

  factory _Session.fromJson(Map<String, dynamic> json) = _$SessionImpl.fromJson;

  @override
  String get sessionId;
  @override
  String get zoneId;
  @override
  String get date;
  @override
  String get status;
  @override
  DateTime get startedAt;
  @override
  DateTime? get endedAt;
  @override
  DateTime? get finalizedAt;
  @override
  int? get presentCount;
  @override
  int? get absentCount;
  @override
  int? get odCount;
  @override
  String? get subject;
  @override
  String? get section;
  @override
  String? get department;
  @override
  String? get teacherId;

  /// Create a copy of Session
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$SessionImplCopyWith<_$SessionImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
