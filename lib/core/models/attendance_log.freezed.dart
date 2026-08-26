// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'attendance_log.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

AttendanceLog _$AttendanceLogFromJson(Map<String, dynamic> json) {
  return _AttendanceLog.fromJson(json);
}

/// @nodoc
mixin _$AttendanceLog {
  String get sessionId => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  DateTime get firstConnectedAt => throw _privateConstructorUsedError;
  DateTime? get lastSeenAt => throw _privateConstructorUsedError;
  int get totalConnectedMinutes => throw _privateConstructorUsedError;
  int? get longestDisconnectMinutes => throw _privateConstructorUsedError;
  bool? get isOverridden => throw _privateConstructorUsedError;
  String? get overriddenBy => throw _privateConstructorUsedError;
  String? get overrideReason => throw _privateConstructorUsedError;

  /// Attendance method: 'BLE' (Bluetooth LE), 'MANUAL', or 'OD'
  String get method => throw _privateConstructorUsedError;

  /// Serializes this AttendanceLog to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of AttendanceLog
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $AttendanceLogCopyWith<AttendanceLog> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $AttendanceLogCopyWith<$Res> {
  factory $AttendanceLogCopyWith(
    AttendanceLog value,
    $Res Function(AttendanceLog) then,
  ) = _$AttendanceLogCopyWithImpl<$Res, AttendanceLog>;
  @useResult
  $Res call({
    String sessionId,
    String studentId,
    String status,
    DateTime firstConnectedAt,
    DateTime? lastSeenAt,
    int totalConnectedMinutes,
    int? longestDisconnectMinutes,
    bool? isOverridden,
    String? overriddenBy,
    String? overrideReason,
    String method,
  });
}

/// @nodoc
class _$AttendanceLogCopyWithImpl<$Res, $Val extends AttendanceLog>
    implements $AttendanceLogCopyWith<$Res> {
  _$AttendanceLogCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of AttendanceLog
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sessionId = null,
    Object? studentId = null,
    Object? status = null,
    Object? firstConnectedAt = null,
    Object? lastSeenAt = freezed,
    Object? totalConnectedMinutes = null,
    Object? longestDisconnectMinutes = freezed,
    Object? isOverridden = freezed,
    Object? overriddenBy = freezed,
    Object? overrideReason = freezed,
    Object? method = null,
  }) {
    return _then(
      _value.copyWith(
            sessionId: null == sessionId
                ? _value.sessionId
                : sessionId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            firstConnectedAt: null == firstConnectedAt
                ? _value.firstConnectedAt
                : firstConnectedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime,
            lastSeenAt: freezed == lastSeenAt
                ? _value.lastSeenAt
                : lastSeenAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            totalConnectedMinutes: null == totalConnectedMinutes
                ? _value.totalConnectedMinutes
                : totalConnectedMinutes // ignore: cast_nullable_to_non_nullable
                      as int,
            longestDisconnectMinutes: freezed == longestDisconnectMinutes
                ? _value.longestDisconnectMinutes
                : longestDisconnectMinutes // ignore: cast_nullable_to_non_nullable
                      as int?,
            isOverridden: freezed == isOverridden
                ? _value.isOverridden
                : isOverridden // ignore: cast_nullable_to_non_nullable
                      as bool?,
            overriddenBy: freezed == overriddenBy
                ? _value.overriddenBy
                : overriddenBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            overrideReason: freezed == overrideReason
                ? _value.overrideReason
                : overrideReason // ignore: cast_nullable_to_non_nullable
                      as String?,
            method: null == method
                ? _value.method
                : method // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$AttendanceLogImplCopyWith<$Res>
    implements $AttendanceLogCopyWith<$Res> {
  factory _$$AttendanceLogImplCopyWith(
    _$AttendanceLogImpl value,
    $Res Function(_$AttendanceLogImpl) then,
  ) = __$$AttendanceLogImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String sessionId,
    String studentId,
    String status,
    DateTime firstConnectedAt,
    DateTime? lastSeenAt,
    int totalConnectedMinutes,
    int? longestDisconnectMinutes,
    bool? isOverridden,
    String? overriddenBy,
    String? overrideReason,
    String method,
  });
}

/// @nodoc
class __$$AttendanceLogImplCopyWithImpl<$Res>
    extends _$AttendanceLogCopyWithImpl<$Res, _$AttendanceLogImpl>
    implements _$$AttendanceLogImplCopyWith<$Res> {
  __$$AttendanceLogImplCopyWithImpl(
    _$AttendanceLogImpl _value,
    $Res Function(_$AttendanceLogImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of AttendanceLog
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? sessionId = null,
    Object? studentId = null,
    Object? status = null,
    Object? firstConnectedAt = null,
    Object? lastSeenAt = freezed,
    Object? totalConnectedMinutes = null,
    Object? longestDisconnectMinutes = freezed,
    Object? isOverridden = freezed,
    Object? overriddenBy = freezed,
    Object? overrideReason = freezed,
    Object? method = null,
  }) {
    return _then(
      _$AttendanceLogImpl(
        sessionId: null == sessionId
            ? _value.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        firstConnectedAt: null == firstConnectedAt
            ? _value.firstConnectedAt
            : firstConnectedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime,
        lastSeenAt: freezed == lastSeenAt
            ? _value.lastSeenAt
            : lastSeenAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        totalConnectedMinutes: null == totalConnectedMinutes
            ? _value.totalConnectedMinutes
            : totalConnectedMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        longestDisconnectMinutes: freezed == longestDisconnectMinutes
            ? _value.longestDisconnectMinutes
            : longestDisconnectMinutes // ignore: cast_nullable_to_non_nullable
                  as int?,
        isOverridden: freezed == isOverridden
            ? _value.isOverridden
            : isOverridden // ignore: cast_nullable_to_non_nullable
                  as bool?,
        overriddenBy: freezed == overriddenBy
            ? _value.overriddenBy
            : overriddenBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        overrideReason: freezed == overrideReason
            ? _value.overrideReason
            : overrideReason // ignore: cast_nullable_to_non_nullable
                  as String?,
        method: null == method
            ? _value.method
            : method // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$AttendanceLogImpl implements _AttendanceLog {
  const _$AttendanceLogImpl({
    required this.sessionId,
    required this.studentId,
    required this.status,
    required this.firstConnectedAt,
    this.lastSeenAt,
    required this.totalConnectedMinutes,
    this.longestDisconnectMinutes,
    this.isOverridden,
    this.overriddenBy,
    this.overrideReason,
    required this.method,
  });

  factory _$AttendanceLogImpl.fromJson(Map<String, dynamic> json) =>
      _$$AttendanceLogImplFromJson(json);

  @override
  final String sessionId;
  @override
  final String studentId;
  @override
  final String status;
  @override
  final DateTime firstConnectedAt;
  @override
  final DateTime? lastSeenAt;
  @override
  final int totalConnectedMinutes;
  @override
  final int? longestDisconnectMinutes;
  @override
  final bool? isOverridden;
  @override
  final String? overriddenBy;
  @override
  final String? overrideReason;

  /// Attendance method: 'BLE' (Bluetooth LE), 'MANUAL', or 'OD'
  @override
  final String method;

  @override
  String toString() {
    return 'AttendanceLog(sessionId: $sessionId, studentId: $studentId, status: $status, firstConnectedAt: $firstConnectedAt, lastSeenAt: $lastSeenAt, totalConnectedMinutes: $totalConnectedMinutes, longestDisconnectMinutes: $longestDisconnectMinutes, isOverridden: $isOverridden, overriddenBy: $overriddenBy, overrideReason: $overrideReason, method: $method)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$AttendanceLogImpl &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.firstConnectedAt, firstConnectedAt) ||
                other.firstConnectedAt == firstConnectedAt) &&
            (identical(other.lastSeenAt, lastSeenAt) ||
                other.lastSeenAt == lastSeenAt) &&
            (identical(other.totalConnectedMinutes, totalConnectedMinutes) ||
                other.totalConnectedMinutes == totalConnectedMinutes) &&
            (identical(
                  other.longestDisconnectMinutes,
                  longestDisconnectMinutes,
                ) ||
                other.longestDisconnectMinutes == longestDisconnectMinutes) &&
            (identical(other.isOverridden, isOverridden) ||
                other.isOverridden == isOverridden) &&
            (identical(other.overriddenBy, overriddenBy) ||
                other.overriddenBy == overriddenBy) &&
            (identical(other.overrideReason, overrideReason) ||
                other.overrideReason == overrideReason) &&
            (identical(other.method, method) || other.method == method));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    sessionId,
    studentId,
    status,
    firstConnectedAt,
    lastSeenAt,
    totalConnectedMinutes,
    longestDisconnectMinutes,
    isOverridden,
    overriddenBy,
    overrideReason,
    method,
  );

  /// Create a copy of AttendanceLog
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$AttendanceLogImplCopyWith<_$AttendanceLogImpl> get copyWith =>
      __$$AttendanceLogImplCopyWithImpl<_$AttendanceLogImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$AttendanceLogImplToJson(this);
  }
}

abstract class _AttendanceLog implements AttendanceLog {
  const factory _AttendanceLog({
    required final String sessionId,
    required final String studentId,
    required final String status,
    required final DateTime firstConnectedAt,
    final DateTime? lastSeenAt,
    required final int totalConnectedMinutes,
    final int? longestDisconnectMinutes,
    final bool? isOverridden,
    final String? overriddenBy,
    final String? overrideReason,
    required final String method,
  }) = _$AttendanceLogImpl;

  factory _AttendanceLog.fromJson(Map<String, dynamic> json) =
      _$AttendanceLogImpl.fromJson;

  @override
  String get sessionId;
  @override
  String get studentId;
  @override
  String get status;
  @override
  DateTime get firstConnectedAt;
  @override
  DateTime? get lastSeenAt;
  @override
  int get totalConnectedMinutes;
  @override
  int? get longestDisconnectMinutes;
  @override
  bool? get isOverridden;
  @override
  String? get overriddenBy;
  @override
  String? get overrideReason;

  /// Attendance method: 'BLE' (Bluetooth LE), 'MANUAL', or 'OD'
  @override
  String get method;

  /// Create a copy of AttendanceLog
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$AttendanceLogImplCopyWith<_$AttendanceLogImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
