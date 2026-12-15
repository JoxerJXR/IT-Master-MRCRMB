import 'package:flutter/material.dart';

/// Theme-specific icon pack. The meaning stays the same while the visual
/// language changes with the selected application theme.
class AppIconTheme extends ThemeExtension<AppIconTheme> {
  final String themeId;
  const AppIconTheme(this.themeId);

  @override
  AppIconTheme copyWith({String? themeId}) =>
      AppIconTheme(themeId ?? this.themeId);

  @override
  AppIconTheme lerp(ThemeExtension<AppIconTheme>? other, double t) {
    if (other is! AppIconTheme) return this;
    return t < 0.5 ? this : other;
  }
}

class AppIcon extends StatelessWidget {
  final IconData icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final TextDirection? textDirection;
  final List<Shadow>? shadows;
  final bool? applyTextScaling;

  const AppIcon(
    this.icon, {
    super.key,
    this.size,
    this.color,
    this.semanticLabel,
    this.textDirection,
    this.shadows,
    this.applyTextScaling,
  });

  @override
  Widget build(BuildContext context) {
    final themeId = Theme.of(context).extension<AppIconTheme>()?.themeId ?? 'light';
    return Icon(
      _themedIcon(icon, themeId),
      size: size,
      color: color,
      semanticLabel: semanticLabel,
      textDirection: textDirection,
      shadows: shadows,
      applyTextScaling: applyTextScaling,
    );
  }

  static IconData _themedIcon(IconData base, String theme) {
    final baseIcons = <IconData>[base];
    bool has(Iterable<IconData> values) => values.any((v) => baseIcons.contains(v));

    if (has([Icons.home, Icons.home_outlined, Icons.home_rounded])) {
      return switch (theme) {
        'anime' => Icons.auto_awesome,
        'cyberpunk' => Icons.memory,
        'it' => Icons.terminal,
        'steampunk' => Icons.settings,
        'disney' => Icons.castle,
        'skyrim' => Icons.shield,
        'gta6' => Icons.location_city,
        'daysgone' => Icons.cabin,
        _ => Icons.home_rounded,
      };
    }
    if (has([Icons.settings, Icons.settings_outlined, Icons.settings_rounded])) {
      return switch (theme) {
        'anime' => Icons.auto_awesome,
        'cyberpunk' => Icons.tune,
        'it' => Icons.developer_mode,
        'steampunk' => Icons.precision_manufacturing,
        'disney' => Icons.auto_fix_high,
        'skyrim' => Icons.build_circle,
        'gta6' => Icons.tune,
        'daysgone' => Icons.build,
        _ => Icons.settings_rounded,
      };
    }
    if (has([Icons.computer, Icons.computer_rounded, Icons.devices, Icons.devices_other,
      Icons.monitor, Icons.desktop_windows, Icons.laptop, Icons.laptop_chromebook])) {
      return switch (theme) {
        'anime' => Icons.laptop_chromebook,
        'cyberpunk' => Icons.memory,
        'it' => Icons.terminal,
        'steampunk' => Icons.precision_manufacturing,
        'disney' => Icons.desktop_mac,
        'skyrim' => Icons.shield,
        'gta6' => Icons.sports_esports,
        'daysgone' => Icons.build_circle,
        _ => Icons.computer,
      };
    }
    if (has([Icons.print, Icons.print_outlined, Icons.print_rounded])) {
      return switch (theme) {
        'anime' => Icons.print_rounded,
        'cyberpunk' => Icons.print,
        'it' => Icons.print,
        'steampunk' => Icons.precision_manufacturing,
        'disney' => Icons.print,
        'skyrim' => Icons.print,
        'gta6' => Icons.print,
        'daysgone' => Icons.print,
        _ => Icons.print,
      };
    }
    if (has([Icons.assignment, Icons.assignment_outlined, Icons.assignment_rounded,
      Icons.description, Icons.description_outlined, Icons.article_outlined])) {
      return switch (theme) {
        'anime' => Icons.auto_stories,
        'cyberpunk' => Icons.article,
        'it' => Icons.code,
        'steampunk' => Icons.menu_book,
        'disney' => Icons.auto_stories,
        'skyrim' => Icons.menu_book,
        'gta6' => Icons.receipt_long,
        'daysgone' => Icons.description,
        _ => Icons.assignment,
      };
    }
    if (has([Icons.qr_code, Icons.qr_code_2, Icons.qr_code_scanner])) {
      return switch (theme) {
        'anime' => Icons.qr_code_2,
        'cyberpunk' => Icons.qr_code_scanner,
        'it' => Icons.qr_code,
        'steampunk' => Icons.qr_code_2,
        'disney' => Icons.qr_code_2,
        'skyrim' => Icons.qr_code_2,
        'gta6' => Icons.qr_code_scanner,
        'daysgone' => Icons.qr_code,
        _ => Icons.qr_code_2,
      };
    }
    if (has([Icons.inventory, Icons.inventory_2, Icons.inventory_2_outlined, Icons.inbox])) {
      return switch (theme) {
        'anime' => Icons.card_giftcard,
        'cyberpunk' => Icons.storage,
        'it' => Icons.storage,
        'steampunk' => Icons.all_inbox,
        'disney' => Icons.toys,
        'skyrim' => Icons.inventory,
        'gta6' => Icons.work,
        'daysgone' => Icons.backpack,
        _ => Icons.inventory_2,
      };
    }
    if (has([Icons.add, Icons.add_box, Icons.add_circle, Icons.add_circle_outline])) {
      return switch (theme) {
        'anime' => Icons.add_circle,
        'cyberpunk' => Icons.add_box,
        'it' => Icons.add_box,
        'steampunk' => Icons.add_circle,
        'disney' => Icons.add_circle,
        'skyrim' => Icons.add_box,
        'gta6' => Icons.add_circle,
        'daysgone' => Icons.add_box,
        _ => Icons.add,
      };
    }
    if (has([Icons.delete, Icons.delete_outline, Icons.delete_forever])) {
      return switch (theme) {
        'anime' => Icons.delete_sweep,
        'cyberpunk' => Icons.delete_forever,
        'it' => Icons.delete_outline,
        'steampunk' => Icons.delete_sweep,
        'disney' => Icons.delete_outline,
        'skyrim' => Icons.delete_forever,
        'gta6' => Icons.delete_sweep,
        'daysgone' => Icons.delete_forever,
        _ => Icons.delete_outline,
      };
    }
    if (has([Icons.search, Icons.search_outlined])) {
      return switch (theme) {
        'anime' => Icons.auto_awesome,
        'cyberpunk' => Icons.radar,
        'it' => Icons.terminal,
        'steampunk' => Icons.search,
        'disney' => Icons.travel_explore,
        'skyrim' => Icons.explore,
        'gta6' => Icons.travel_explore,
        'daysgone' => Icons.search,
        _ => Icons.search,
      };
    }
    if (has([Icons.lock, Icons.lock_outline, Icons.lock_open, Icons.password,
      Icons.fingerprint, Icons.security])) {
      return switch (theme) {
        'anime' => Icons.favorite,
        'cyberpunk' => Icons.security,
        'it' => Icons.verified_user,
        'steampunk' => Icons.lock_clock,
        'disney' => Icons.auto_awesome,
        'skyrim' => Icons.shield,
        'gta6' => Icons.security,
        'daysgone' => Icons.shield,
        _ => Icons.lock,
      };
    }
    if (has([Icons.build, Icons.build_circle, Icons.handyman, Icons.handyman_outlined])) {
      return switch (theme) {
        'anime' => Icons.auto_fix_high,
        'cyberpunk' => Icons.electrical_services,
        'it' => Icons.developer_board,
        'steampunk' => Icons.precision_manufacturing,
        'disney' => Icons.auto_fix_high,
        'skyrim' => Icons.construction,
        'gta6' => Icons.build,
        'daysgone' => Icons.handyman,
        _ => Icons.build,
      };
    }
    if (has([Icons.warning, Icons.warning_amber, Icons.warning_amber_outlined,
      Icons.error_outline, Icons.priority_high])) {
      return switch (theme) {
        'anime' => Icons.heart_broken,
        'cyberpunk' => Icons.bolt,
        'it' => Icons.notification_important,
        'steampunk' => Icons.warning_amber,
        'disney' => Icons.crisis_alert,
        'skyrim' => Icons.dangerous,
        'gta6' => Icons.warning,
        'daysgone' => Icons.report_problem,
        _ => Icons.warning_amber,
      };
    }
    if (has([Icons.person, Icons.person_add, Icons.person_add_alt,
      Icons.assignment_ind, Icons.badge_outlined])) {
      return switch (theme) {
        'anime' => Icons.face_retouching_natural,
        'cyberpunk' => Icons.manage_accounts,
        'it' => Icons.account_box,
        'steampunk' => Icons.engineering,
        'disney' => Icons.face,
        'skyrim' => Icons.person,
        'gta6' => Icons.badge,
        'daysgone' => Icons.person,
        _ => Icons.person,
      };
    }
    if (has([Icons.history, Icons.history_toggle_off])) {
      return switch (theme) {
        'anime' => Icons.auto_awesome,
        'cyberpunk' => Icons.history,
        'it' => Icons.terminal,
        'steampunk' => Icons.watch_later,
        'disney' => Icons.auto_stories,
        'skyrim' => Icons.history,
        'gta6' => Icons.history,
        'daysgone' => Icons.history,
        _ => Icons.history,
      };
    }
    if (has([Icons.download, Icons.file_download, Icons.file_download_outlined])) {
      return switch (theme) {
        'anime' => Icons.download_for_offline,
        'cyberpunk' => Icons.downloading,
        'it' => Icons.file_download,
        'steampunk' => Icons.archive,
        'disney' => Icons.download_for_offline,
        'skyrim' => Icons.download,
        'gta6' => Icons.download,
        'daysgone' => Icons.download,
        _ => Icons.download,
      };
    }
    if (has([Icons.share, Icons.share_outlined])) {
      return switch (theme) {
        'anime' => Icons.favorite,
        'cyberpunk' => Icons.hub,
        'it' => Icons.share,
        'steampunk' => Icons.share,
        'disney' => Icons.celebration,
        'skyrim' => Icons.share,
        'gta6' => Icons.share,
        'daysgone' => Icons.share,
        _ => Icons.share,
      };
    }
    if (has([Icons.calendar_month, Icons.event_available])) {
      return switch (theme) {
        'anime' => Icons.event,
        'cyberpunk' => Icons.calendar_view_month,
        'it' => Icons.calendar_today,
        'steampunk' => Icons.watch_later,
        'disney' => Icons.celebration,
        'skyrim' => Icons.event,
        'gta6' => Icons.date_range,
        'daysgone' => Icons.calendar_month,
        _ => Icons.calendar_month,
      };
    }
    if (has([Icons.router, Icons.router_outlined, Icons.lan, Icons.network_check,
      Icons.network_check_rounded, Icons.wifi])) {
      return switch (theme) {
        'anime' => Icons.wifi,
        'cyberpunk' => Icons.hub,
        'it' => Icons.lan,
        'steampunk' => Icons.settings_ethernet,
        'disney' => Icons.router,
        'skyrim' => Icons.router,
        'gta6' => Icons.network_check,
        'daysgone' => Icons.router,
        _ => Icons.router,
      };
    }
    if (has([Icons.analytics_outlined, Icons.bar_chart_rounded, Icons.table_view])) {
      return switch (theme) {
        'anime' => Icons.auto_graph,
        'cyberpunk' => Icons.show_chart,
        'it' => Icons.query_stats,
        'steampunk' => Icons.bar_chart,
        'disney' => Icons.insert_chart,
        'skyrim' => Icons.assessment,
        'gta6' => Icons.show_chart,
        'daysgone' => Icons.bar_chart,
        _ => Icons.analytics,
      };
    }
    if (has([Icons.backup_outlined, Icons.restore, Icons.save_alt])) {
      return switch (theme) {
        'anime' => Icons.cloud_done,
        'cyberpunk' => Icons.cloud_sync,
        'it' => Icons.storage,
        'steampunk' => Icons.archive,
        'disney' => Icons.cloud_upload,
        'skyrim' => Icons.save,
        'gta6' => Icons.cloud_upload,
        'daysgone' => Icons.inventory,
        _ => Icons.backup,
      };
    }
    if (has([Icons.business_outlined])) {
      return switch (theme) {
        'anime' => Icons.apartment,
        'cyberpunk' => Icons.location_city,
        'it' => Icons.business,
        'steampunk' => Icons.factory,
        'disney' => Icons.castle,
        'skyrim' => Icons.castle,
        'gta6' => Icons.location_city,
        'daysgone' => Icons.factory,
        _ => Icons.business,
      };
    }
    if (has([Icons.vpn_key_outlined])) {
      return switch (theme) {
        'anime' => Icons.key,
        'cyberpunk' => Icons.vpn_key,
        'it' => Icons.key,
        'steampunk' => Icons.key,
        'disney' => Icons.auto_awesome,
        'skyrim' => Icons.key,
        'gta6' => Icons.key,
        'daysgone' => Icons.key,
        _ => Icons.vpn_key,
      };
    }
    if (has([Icons.info_outline, Icons.info_outline_rounded])) {
      return switch (theme) {
        'anime' => Icons.auto_awesome,
        'cyberpunk' => Icons.info,
        'it' => Icons.terminal,
        'steampunk' => Icons.menu_book,
        'disney' => Icons.stars,
        'skyrim' => Icons.menu_book,
        'gta6' => Icons.info,
        'daysgone' => Icons.info,
        _ => Icons.info,
      };
    }
    if (has([Icons.menu_book_outlined, Icons.note_add_outlined, Icons.note_alt_outlined])) {
      return switch (theme) {
        'anime' => Icons.auto_stories,
        'cyberpunk' => Icons.article,
        'it' => Icons.code,
        'steampunk' => Icons.menu_book,
        'disney' => Icons.auto_stories,
        'skyrim' => Icons.menu_book,
        'gta6' => Icons.receipt_long,
        'daysgone' => Icons.description,
        _ => Icons.menu_book,
      };
    }
    if (has([Icons.local_shipping, Icons.local_shipping_outlined])) {
      return switch (theme) {
        'anime' => Icons.local_shipping,
        'cyberpunk' => Icons.delivery_dining,
        'it' => Icons.local_shipping,
        'steampunk' => Icons.precision_manufacturing,
        'disney' => Icons.local_shipping,
        'skyrim' => Icons.local_shipping,
        'gta6' => Icons.local_shipping,
        'daysgone' => Icons.local_shipping,
        _ => Icons.local_shipping,
      };
    }
    if (has([Icons.edit_outlined])) {
      return switch (theme) {
        'anime' => Icons.draw,
        'cyberpunk' => Icons.edit_note,
        'it' => Icons.code,
        'steampunk' => Icons.edit,
        'disney' => Icons.draw,
        'skyrim' => Icons.edit,
        'gta6' => Icons.edit_note,
        'daysgone' => Icons.edit,
        _ => Icons.edit,
      };
    }
    if (has([Icons.save, Icons.save_outlined])) {
      return switch (theme) {
        'anime' => Icons.bookmark,
        'cyberpunk' => Icons.save,
        'it' => Icons.save,
        'steampunk' => Icons.archive,
        'disney' => Icons.bookmark,
        'skyrim' => Icons.save,
        'gta6' => Icons.save,
        'daysgone' => Icons.save,
        _ => Icons.save,
      };
    }
    if (has([Icons.refresh])) {
      return switch (theme) {
        'anime' => Icons.auto_awesome,
        'cyberpunk' => Icons.sync,
        'it' => Icons.sync,
        'steampunk' => Icons.settings_backup_restore,
        'disney' => Icons.refresh,
        'skyrim' => Icons.replay,
        'gta6' => Icons.sync,
        'daysgone' => Icons.refresh,
        _ => Icons.refresh,
      };
    }
    if (has([Icons.check_circle_outline, Icons.assignment_turned_in_outlined,
      Icons.verified_user_outlined])) {
      return switch (theme) {
        'anime' => Icons.favorite,
        'cyberpunk' => Icons.verified,
        'it' => Icons.task_alt,
        'steampunk' => Icons.verified,
        'disney' => Icons.stars,
        'skyrim' => Icons.shield,
        'gta6' => Icons.verified,
        'daysgone' => Icons.task_alt,
        _ => Icons.check_circle,
      };
    }
    if (has([Icons.notifications_active_outlined])) {
      return switch (theme) {
        'anime' => Icons.notifications_active,
        'cyberpunk' => Icons.bolt,
        'it' => Icons.notification_important,
        'steampunk' => Icons.notifications_active,
        'disney' => Icons.campaign,
        'skyrim' => Icons.notifications_active,
        'gta6' => Icons.notifications_active,
        'daysgone' => Icons.notifications_active,
        _ => Icons.notifications_active,
      };
    }
    if (has([Icons.dashboard_customize_outlined, Icons.grid_view_rounded,
      Icons.apps_outlined])) {
      return switch (theme) {
        'anime' => Icons.auto_awesome_mosaic,
        'cyberpunk' => Icons.dashboard,
        'it' => Icons.developer_board,
        'steampunk' => Icons.dashboard,
        'disney' => Icons.widgets,
        'skyrim' => Icons.dashboard,
        'gta6' => Icons.dashboard,
        'daysgone' => Icons.dashboard,
        _ => Icons.dashboard,
      };
    }
    if (has([Icons.swap_horiz, Icons.swap_vert])) {
      return switch (theme) {
        'anime' => Icons.compare_arrows,
        'cyberpunk' => Icons.sync_alt,
        'it' => Icons.swap_horiz,
        'steampunk' => Icons.settings_ethernet,
        'disney' => Icons.compare_arrows,
        'skyrim' => Icons.swap_horiz,
        'gta6' => Icons.sync_alt,
        'daysgone' => Icons.swap_horiz,
        _ => Icons.swap_horiz,
      };
    }
    if (has([Icons.picture_as_pdf_outlined])) {
      return switch (theme) {
        'anime' => Icons.picture_as_pdf,
        'cyberpunk' => Icons.picture_as_pdf,
        'it' => Icons.description,
        'steampunk' => Icons.picture_as_pdf,
        'disney' => Icons.picture_as_pdf,
        'skyrim' => Icons.menu_book,
        'gta6' => Icons.picture_as_pdf,
        'daysgone' => Icons.description,
        _ => Icons.picture_as_pdf,
      };
    }
    if (has([Icons.clear])) {
      return switch (theme) {
        'anime' => Icons.close,
        'cyberpunk' => Icons.cancel,
        'it' => Icons.close,
        'steampunk' => Icons.close,
        'disney' => Icons.close,
        'skyrim' => Icons.close,
        'gta6' => Icons.close,
        'daysgone' => Icons.close,
        _ => Icons.close,
      };
    }
    return base;
  }
}
