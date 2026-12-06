import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'app_colors.dart';

/// Standardized icon sizing scale for GTD MOVLOG.
///
/// Follows the GTD visual consistency specification:
/// - Bottom navigation: 24 px (`nav`)
/// - Icon in card: 22–24 px (`card` / `cardLg`)
/// - Icon in form: 20–22 px (`form`)
/// - Icon action button: 20–24 px (`action`)
/// - Icon status: 18–20 px (`status`)
abstract class AppIconSize {
  /// Extra small inline metadata icon (16.0)
  static const double xs = 16.0;

  /// Status / badge / chip icon (18.0)
  static const double status = 18.0;
  static const double sm = 18.0;

  /// Form input & standard action button icon (20.0)
  static const double form = 20.0;
  static const double action = 20.0;
  static const double md = 20.0;

  /// Card header & list item icon (22.0)
  static const double card = 22.0;

  /// Bottom navigation & primary header icon (24.0)
  static const double nav = 24.0;
  static const double cardLg = 24.0;
  static const double lg = 24.0;

  /// Extra large empty-state / hero icon (28.0)
  static const double xl = 28.0;
}

/// Centralized Material Symbols Rounded (`material_symbols_icons`) catalog for GTD MOVLOG.
///
/// Usage rules:
/// - Single icon library (`Symbols.*_rounded`) across the entire mobile app.
/// - Default state: Rounded Outlined (`fill: 0.0`, `weight: 400`, `opticalSize: 24`).
/// - Active/Selected state: Rounded Filled (`fill: 1.0`, `weight: 500`, `opticalSize: 24`).
abstract class AppIcons {
  // 1. Core Navigation & Primary Mapping
  static const IconData home = Symbols.home_rounded;
  static const IconData homeInactive = Symbols.home_rounded;
  static const IconData tasks = Symbols.assignment_rounded;
  static const IconData assignments = Symbols.assignment_rounded;
  static const IconData assignmentsInactive = Symbols.assignment_rounded;
  static const IconData sync = Symbols.sync_rounded;
  static const IconData profile = Symbols.person_rounded;
  static const IconData profileInactive = Symbols.person_rounded;
  static const IconData settings = Symbols.settings_rounded;
  static const IconData notification = Symbols.notifications_rounded;
  static const IconData history = Symbols.history_rounded;

  // 2. Logistics, Fleet & Operational Objects
  static const IconData shipment = Symbols.local_shipping_rounded;
  static const IconData truck = Symbols.local_shipping_rounded;
  static const IconData ship = Symbols.directions_boat_rounded;
  static const IconData vessel = Symbols.directions_boat_rounded;
  static const IconData barge = Symbols.anchor_rounded;
  static const IconData anchor = Symbols.anchor_rounded;
  static const IconData sailing = Symbols.sailing_rounded;
  static const IconData departureBoard = Symbols.departure_board_rounded;
  static const IconData warehouse = Symbols.warehouse_rounded;
  static const IconData unarchive = Symbols.unarchive_rounded;
  static const IconData link = Symbols.link_rounded;
  static const IconData cargo = Symbols.inventory_2_rounded;
  static const IconData packingList = Symbols.fact_check_rounded;
  static const IconData weight = Symbols.scale_rounded;
  static const IconData route = Symbols.route_rounded;
  static const IconData equipment = Symbols.precision_manufacturing_rounded;
  static const IconData build = Symbols.handyman_rounded;
  static const IconData verifiedUser = Symbols.verified_user_rounded;

  // 3. Location & GPS
  static const IconData site = Symbols.location_on_rounded;
  static const IconData location = Symbols.location_on_rounded;
  static const IconData locationOutline = Symbols.location_on_rounded;
  static const IconData locationOff = Symbols.location_off_rounded;
  static const IconData gps = Symbols.my_location_rounded;
  static const IconData map = Symbols.map_rounded;

  // 4. Reports, Camera, Media & Cloud Actions
  static const IconData report = Symbols.description_rounded;
  static const IconData reportDone = Symbols.assignment_turned_in_rounded;
  static const IconData camera = Symbols.photo_camera_rounded;
  static const IconData addPhoto = Symbols.add_a_photo_rounded;
  static const IconData flipCamera = Symbols.cameraswitch_rounded;
  static const IconData cropFree = Symbols.crop_free_rounded;
  static const IconData gallery = Symbols.image_rounded;
  static const IconData photoLibrary = Symbols.photo_library_rounded;
  static const IconData brokenImage = Symbols.broken_image_rounded;
  static const IconData upload = Symbols.cloud_upload_rounded;
  static const IconData download = Symbols.cloud_download_rounded;
  static const IconData draft = Symbols.bookmark_rounded;
  static const IconData notes = Symbols.notes_rounded;
  static const IconData calendar = Symbols.calendar_today_rounded;

  // 5. Status, Feedback & Connectivity
  static const IconData success = Symbols.check_circle_rounded;
  static const IconData checkCircle = Symbols.check_circle_rounded;
  static const IconData check = Symbols.check_rounded;
  static const IconData error = Symbols.cancel_rounded;
  static const IconData cancel = Symbols.cancel_rounded;
  static const IconData warning = Symbols.warning_rounded;
  static const IconData pending = Symbols.schedule_rounded;
  static const IconData time = Symbols.schedule_rounded;
  static const IconData clock = Symbols.schedule_rounded;
  static const IconData offline = Symbols.cloud_off_rounded;
  static const IconData online = Symbols.cloud_done_rounded;
  static const IconData info = Symbols.info_rounded;
  static const IconData help = Symbols.help_rounded;
  static const IconData bolt = Symbols.bolt_rounded;
  static const IconData radioUnchecked = Symbols.radio_button_unchecked_rounded;

  // 6. Search, Filter & UI Controls
  static const IconData search = Symbols.search_rounded;
  static const IconData searchOff = Symbols.search_off_rounded;
  static const IconData filter = Symbols.filter_list_rounded;
  static const IconData refresh = Symbols.refresh_rounded;
  static const IconData add = Symbols.add_rounded;
  static const IconData addCircle = Symbols.add_circle_rounded;
  static const IconData close = Symbols.close_rounded;
  static const IconData delete = Symbols.delete_rounded;
  static const IconData arrowBack = Symbols.arrow_back_rounded;
  static const IconData arrowForward = Symbols.arrow_forward_rounded;
  static const IconData chevronRight = Symbols.chevron_right_rounded;
  static const IconData chevronUp = Symbols.keyboard_arrow_up_rounded;
  static const IconData chevronDown = Symbols.keyboard_arrow_down_rounded;
  static const IconData arrowDropDown = Symbols.arrow_drop_down_rounded;
  static const IconData inbox = Symbols.inbox_rounded;

  // 7. Auth, Profile & Preferences
  static const IconData lock = Symbols.lock_rounded;
  static const IconData visibility = Symbols.visibility_rounded;
  static const IconData visibilityOff = Symbols.visibility_off_rounded;
  static const IconData login = Symbols.login_rounded;
  static const IconData logout = Symbols.logout_rounded;
  static const IconData people = Symbols.group_rounded;
  static const IconData badge = Symbols.badge_rounded;
  static const IconData fingerprint = Symbols.fingerprint_rounded;
  static const IconData palette = Symbols.palette_rounded;
  static const IconData domain = Symbols.domain_rounded;
  static const IconData privacyTip = Symbols.privacy_tip_rounded;
  static const IconData gavel = Symbols.gavel_rounded;
  static const IconData verified = Symbols.verified_rounded;
  static const IconData lightMode = Symbols.light_mode_rounded;
  static const IconData darkMode = Symbols.dark_mode_rounded;
  static const IconData contrast = Symbols.contrast_rounded;
  static const IconData translate = Symbols.translate_rounded;
  static const IconData chatBubble = Symbols.chat_bubble_rounded;
  static const IconData phoneInTalk = Symbols.phone_in_talk_rounded;
  static const IconData email = Symbols.mail_rounded;
  static const IconData phone = Symbols.call_rounded;
  static const IconData business = Symbols.business_rounded;
}

/// Reusable Material Symbols Rounded icon widget with consistent optical size,
/// stroke weight, and outlined (`fill: 0`) vs filled (`fill: 1`) state support.
class GtdIcon extends StatelessWidget {
  const GtdIcon(
    this.icon, {
    super.key,
    this.size = AppIconSize.card,
    this.color,
    this.filled = false,
    this.weight,
    this.opticalSize = 24.0,
    this.semanticLabel,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final bool filled;
  final double? weight;
  final double opticalSize;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Icon(
      icon,
      size: size,
      color: color,
      fill: filled ? 1.0 : 0.0,
      weight: weight ?? (filled ? 500.0 : 400.0),
      opticalSize: opticalSize,
      semanticLabel: semanticLabel,
    );
  }
}

/// Reusable Gojek-style tonal icon container (squircle or circular).
class GtdIconBadge extends StatelessWidget {
  const GtdIconBadge({
    super.key,
    required this.icon,
    this.color = AppColors.primary,
    this.backgroundColor,
    this.size = 40.0,
    this.iconSize = AppIconSize.card,
    this.borderRadius = 12.0,
    this.isCircle = false,
    this.borderColor,
    this.filled = false,
  });

  final IconData icon;
  final Color color;
  final Color? backgroundColor;
  final double size;
  final double iconSize;
  final double borderRadius;
  final bool isCircle;
  final Color? borderColor;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final effectiveBg = backgroundColor ?? color.withValues(alpha: 0.1);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: effectiveBg,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: isCircle ? null : BorderRadius.circular(borderRadius),
        border: borderColor != null
            ? Border.all(color: borderColor!, width: 1.0)
            : null,
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: iconSize,
        color: color,
        fill: filled ? 1.0 : 0.0,
        weight: filled ? 500.0 : 400.0,
        opticalSize: 24.0,
      ),
    );
  }
}
