import 'package:flutter/material.dart';

/// Centralized icon system for Repogent.
///
/// ROOT CAUSE FIX: The icon problem (□ / empty squares / wrong glyphs) was
/// caused by mixing three different icon font families:
///   1. Material Icons default (Icons.person, Icons.lock, etc.)
///   2. Material Icons Outlined (Icons.notifications_outlined, etc.)
///   3. Material Symbols Rounded (Icons.school_rounded, etc.)
///
/// On web, each family is a separate font file. When Flutter's tree-shaking
/// or font loading fails to include a glyph from a font that isn't loaded,
/// the browser falls back to a placeholder square.
///
/// FIX: Every icon in the app now uses ONLY Material Symbols Rounded
/// (the `_rounded` suffix). This guarantees a single font family is loaded
/// and every glyph renders correctly on all platforms.
class AppIcons {
  AppIcons._();

  // Navigation
  static const IconData dashboard = Icons.dashboard_rounded;
  static const IconData settings = Icons.settings_rounded;
  static const IconData notifications = Icons.notifications_rounded;
  static const IconData back = Icons.arrow_back_rounded;
  static const IconData forward = Icons.arrow_forward_rounded;
  static const IconData chevronRight = Icons.chevron_right_rounded;
  static const IconData chevronLeft = Icons.chevron_left_rounded;
  static const IconData menu = Icons.menu_rounded;
  static const IconData close = Icons.close_rounded;
  static const IconData add = Icons.add_rounded;
  static const IconData refresh = Icons.refresh_rounded;
  static const IconData search = Icons.search_rounded;
  static const IconData filter = Icons.filter_list_rounded;
  static const IconData more = Icons.more_horiz_rounded;

  // Auth
  static const IconData login = Icons.login_rounded;
  static const IconData logout = Icons.logout_rounded;
  static const IconData person = Icons.person_rounded;
  static const IconData personAdd = Icons.person_add_rounded;
  static const IconData email = Icons.mail_rounded;
  static const IconData lock = Icons.lock_rounded;
  static const IconData visibility = Icons.visibility_rounded;
  static const IconData visibilityOff = Icons.visibility_off_rounded;
  static const IconData shield = Icons.shield_rounded;
  static const IconData school = Icons.school_rounded;
  static const IconData radar = Icons.radar_rounded;
  static const IconData badge = Icons.badge_rounded;
  static const IconData adminPanel = Icons.admin_panel_settings_rounded;

  // Roles
  static const IconData student = Icons.school_rounded;
  static const IconData teacher = Icons.person_rounded;
  static const IconData admin = Icons.shield_rounded;

  // BLE
  static const IconData bluetoothConnected = Icons.bluetooth_connected_rounded;
  static const IconData bluetoothSearching = Icons.bluetooth_searching_rounded;
  static const IconData bluetoothDisabled = Icons.bluetooth_disabled_rounded;
  static const IconData sensors = Icons.sensors_rounded;
  static const IconData signal = Icons.signal_cellular_alt_rounded;
  static const IconData signalOff = Icons.signal_cellular_off_rounded;

  // Attendance
  static const IconData check = Icons.check_rounded;
  static const IconData checkCircle = Icons.check_circle_rounded;
  static const IconData cancel = Icons.cancel_rounded;
  static const IconData error = Icons.error_rounded;
  static const IconData warning = Icons.warning_amber_rounded;
  static const IconData info = Icons.info_rounded;
  static const IconData trendingUp = Icons.trending_up_rounded;
  static const IconData calendar = Icons.calendar_month_rounded;
  static const IconData calendarToday = Icons.calendar_today_rounded;
  static const IconData schedule = Icons.schedule_rounded;
  static const IconData location = Icons.location_on_rounded;
  static const IconData people = Icons.people_rounded;
  static const IconData personOff = Icons.person_off_rounded;
  static const IconData peopleAlt = Icons.people_alt_rounded;
  static const IconData history = Icons.history_rounded;
  static const IconData requestPage = Icons.request_page_rounded;
  static const IconData approval = Icons.approval_rounded;
  static const IconData assessment = Icons.assessment_rounded;
  static const IconData analytics = Icons.analytics_rounded;
  static const IconData barChart = Icons.bar_chart_rounded;
  static const IconData playCircle = Icons.play_circle_rounded;
  static const IconData playCircleOutline = Icons.play_circle_outline_rounded;
  static const IconData stop = Icons.stop_rounded;
  static const IconData play = Icons.play_arrow_rounded;
  static const IconData inbox = Icons.inbox_rounded;
  static const IconData copy = Icons.copy_rounded;
  static const IconData edit = Icons.edit_rounded;
  static const IconData delete = Icons.delete_rounded;
  static const IconData addLocation = Icons.add_location_rounded;
  static const IconData group = Icons.group_rounded;
  static const IconData business = Icons.business_rounded;
  static const IconData numbers = Icons.numbers_rounded;
  static const IconData confirmationNumber = Icons.confirmation_number_rounded;
  static const IconData description = Icons.description_rounded;
  static const IconData privacyTip = Icons.privacy_tip_rounded;
  static const IconData sunny = Icons.wb_sunny_rounded;
  static const IconData twilight = Icons.wb_twilight_rounded;
  static const IconData refreshRounded = Icons.refresh_rounded;
  static const IconData errorOutline = Icons.error_outline_rounded;
  static const IconData warningAmber = Icons.warning_amber_rounded;
  static const IconData upload = Icons.upload_rounded;
  static const IconData autoAwesome = Icons.auto_awesome_rounded;
  static const IconData book = Icons.book_rounded;
  static const IconData timer = Icons.timer_rounded;
  static const IconData phone = Icons.phone_rounded;
}
