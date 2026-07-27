import 'package:freezed_annotation/freezed_annotation.dart';

part 'od_request.freezed.dart';
part 'od_request.g.dart';

@freezed
class ODRequest with _$ODRequest {
  const factory ODRequest({
    required String requestId,
    required String studentId,
    required String type,
    String? sessionId,
    required String reason,
    required String description,
    required String status,
    String? approvedBy,
    required DateTime timestamp,
  }) = _ODRequest;

  factory ODRequest.fromJson(Map<String, dynamic> json) => _$ODRequestFromJson(json);
}
