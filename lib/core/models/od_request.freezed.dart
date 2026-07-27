// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'od_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

ODRequest _$ODRequestFromJson(Map<String, dynamic> json) {
  return _ODRequest.fromJson(json);
}

/// @nodoc
mixin _$ODRequest {
  String get requestId => throw _privateConstructorUsedError;
  String get studentId => throw _privateConstructorUsedError;
  String get type => throw _privateConstructorUsedError;
  String? get sessionId => throw _privateConstructorUsedError;
  String get reason => throw _privateConstructorUsedError;
  String get description => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;
  String? get approvedBy => throw _privateConstructorUsedError;
  DateTime get timestamp => throw _privateConstructorUsedError;

  /// Serializes this ODRequest to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of ODRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $ODRequestCopyWith<ODRequest> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $ODRequestCopyWith<$Res> {
  factory $ODRequestCopyWith(ODRequest value, $Res Function(ODRequest) then) =
      _$ODRequestCopyWithImpl<$Res, ODRequest>;
  @useResult
  $Res call({
    String requestId,
    String studentId,
    String type,
    String? sessionId,
    String reason,
    String description,
    String status,
    String? approvedBy,
    DateTime timestamp,
  });
}

/// @nodoc
class _$ODRequestCopyWithImpl<$Res, $Val extends ODRequest>
    implements $ODRequestCopyWith<$Res> {
  _$ODRequestCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of ODRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? requestId = null,
    Object? studentId = null,
    Object? type = null,
    Object? sessionId = freezed,
    Object? reason = null,
    Object? description = null,
    Object? status = null,
    Object? approvedBy = freezed,
    Object? timestamp = null,
  }) {
    return _then(
      _value.copyWith(
            requestId: null == requestId
                ? _value.requestId
                : requestId // ignore: cast_nullable_to_non_nullable
                      as String,
            studentId: null == studentId
                ? _value.studentId
                : studentId // ignore: cast_nullable_to_non_nullable
                      as String,
            type: null == type
                ? _value.type
                : type // ignore: cast_nullable_to_non_nullable
                      as String,
            sessionId: freezed == sessionId
                ? _value.sessionId
                : sessionId // ignore: cast_nullable_to_non_nullable
                      as String?,
            reason: null == reason
                ? _value.reason
                : reason // ignore: cast_nullable_to_non_nullable
                      as String,
            description: null == description
                ? _value.description
                : description // ignore: cast_nullable_to_non_nullable
                      as String,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
            approvedBy: freezed == approvedBy
                ? _value.approvedBy
                : approvedBy // ignore: cast_nullable_to_non_nullable
                      as String?,
            timestamp: null == timestamp
                ? _value.timestamp
                : timestamp // ignore: cast_nullable_to_non_nullable
                      as DateTime,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$ODRequestImplCopyWith<$Res>
    implements $ODRequestCopyWith<$Res> {
  factory _$$ODRequestImplCopyWith(
    _$ODRequestImpl value,
    $Res Function(_$ODRequestImpl) then,
  ) = __$$ODRequestImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String requestId,
    String studentId,
    String type,
    String? sessionId,
    String reason,
    String description,
    String status,
    String? approvedBy,
    DateTime timestamp,
  });
}

/// @nodoc
class __$$ODRequestImplCopyWithImpl<$Res>
    extends _$ODRequestCopyWithImpl<$Res, _$ODRequestImpl>
    implements _$$ODRequestImplCopyWith<$Res> {
  __$$ODRequestImplCopyWithImpl(
    _$ODRequestImpl _value,
    $Res Function(_$ODRequestImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of ODRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? requestId = null,
    Object? studentId = null,
    Object? type = null,
    Object? sessionId = freezed,
    Object? reason = null,
    Object? description = null,
    Object? status = null,
    Object? approvedBy = freezed,
    Object? timestamp = null,
  }) {
    return _then(
      _$ODRequestImpl(
        requestId: null == requestId
            ? _value.requestId
            : requestId // ignore: cast_nullable_to_non_nullable
                  as String,
        studentId: null == studentId
            ? _value.studentId
            : studentId // ignore: cast_nullable_to_non_nullable
                  as String,
        type: null == type
            ? _value.type
            : type // ignore: cast_nullable_to_non_nullable
                  as String,
        sessionId: freezed == sessionId
            ? _value.sessionId
            : sessionId // ignore: cast_nullable_to_non_nullable
                  as String?,
        reason: null == reason
            ? _value.reason
            : reason // ignore: cast_nullable_to_non_nullable
                  as String,
        description: null == description
            ? _value.description
            : description // ignore: cast_nullable_to_non_nullable
                  as String,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
        approvedBy: freezed == approvedBy
            ? _value.approvedBy
            : approvedBy // ignore: cast_nullable_to_non_nullable
                  as String?,
        timestamp: null == timestamp
            ? _value.timestamp
            : timestamp // ignore: cast_nullable_to_non_nullable
                  as DateTime,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$ODRequestImpl implements _ODRequest {
  const _$ODRequestImpl({
    required this.requestId,
    required this.studentId,
    required this.type,
    this.sessionId,
    required this.reason,
    required this.description,
    required this.status,
    this.approvedBy,
    required this.timestamp,
  });

  factory _$ODRequestImpl.fromJson(Map<String, dynamic> json) =>
      _$$ODRequestImplFromJson(json);

  @override
  final String requestId;
  @override
  final String studentId;
  @override
  final String type;
  @override
  final String? sessionId;
  @override
  final String reason;
  @override
  final String description;
  @override
  final String status;
  @override
  final String? approvedBy;
  @override
  final DateTime timestamp;

  @override
  String toString() {
    return 'ODRequest(requestId: $requestId, studentId: $studentId, type: $type, sessionId: $sessionId, reason: $reason, description: $description, status: $status, approvedBy: $approvedBy, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$ODRequestImpl &&
            (identical(other.requestId, requestId) ||
                other.requestId == requestId) &&
            (identical(other.studentId, studentId) ||
                other.studentId == studentId) &&
            (identical(other.type, type) || other.type == type) &&
            (identical(other.sessionId, sessionId) ||
                other.sessionId == sessionId) &&
            (identical(other.reason, reason) || other.reason == reason) &&
            (identical(other.description, description) ||
                other.description == description) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.approvedBy, approvedBy) ||
                other.approvedBy == approvedBy) &&
            (identical(other.timestamp, timestamp) ||
                other.timestamp == timestamp));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    requestId,
    studentId,
    type,
    sessionId,
    reason,
    description,
    status,
    approvedBy,
    timestamp,
  );

  /// Create a copy of ODRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$ODRequestImplCopyWith<_$ODRequestImpl> get copyWith =>
      __$$ODRequestImplCopyWithImpl<_$ODRequestImpl>(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$ODRequestImplToJson(this);
  }
}

abstract class _ODRequest implements ODRequest {
  const factory _ODRequest({
    required final String requestId,
    required final String studentId,
    required final String type,
    final String? sessionId,
    required final String reason,
    required final String description,
    required final String status,
    final String? approvedBy,
    required final DateTime timestamp,
  }) = _$ODRequestImpl;

  factory _ODRequest.fromJson(Map<String, dynamic> json) =
      _$ODRequestImpl.fromJson;

  @override
  String get requestId;
  @override
  String get studentId;
  @override
  String get type;
  @override
  String? get sessionId;
  @override
  String get reason;
  @override
  String get description;
  @override
  String get status;
  @override
  String? get approvedBy;
  @override
  DateTime get timestamp;

  /// Create a copy of ODRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$ODRequestImplCopyWith<_$ODRequestImpl> get copyWith =>
      throw _privateConstructorUsedError;
}
