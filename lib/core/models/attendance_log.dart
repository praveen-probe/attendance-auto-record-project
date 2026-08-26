import 'package:freezed_annotation/freezed_annotation.dart';

part 'attendance_log.freezed.dart';
part 'attendance_log.g.dart';

@freezed
class AttendanceLog with _$AttendanceLog {
  const factory AttendanceLog({
    required String sessionId,
    required String studentId,
    required String status,
    required DateTime firstConnectedAt,
    DateTime? lastSeenAt,
    required int totalConnectedMinutes,
    int? longestDisconnectMinutes,
    bool? isOverridden,
    String? overriddenBy,
    String? overrideReason,
    /// Attendance method: 'BLE' (Bluetooth LE), 'MANUAL', or 'OD'
    required String method,
  }) = _AttendanceLog;

  factory AttendanceLog.fromJson(Map<String, dynamic> json) => _$AttendanceLogFromJson(json);
}