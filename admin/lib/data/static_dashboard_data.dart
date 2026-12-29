import 'package:flutter/widgets.dart';

import '../widgets/skote_kit.dart';

/// [id] selects the screen; [label] is what the sidebar shows.
class SidebarSubItem {
  final String id;
  final String? _label;

  const SidebarSubItem(this.id, [this._label]);

  String get label => _label ?? id;
}

class SidebarItemData {
  final String title;
  final IconData icon;
  final List<SidebarSubItem> subItems;

  const SidebarItemData({
    required this.title,
    required this.icon,
    this.subItems = const [],
  });
}

class KpiCardData {
  final String label;
  final String value;
  final IconData icon;

  const KpiCardData({
    required this.label,
    required this.value,
    required this.icon,
  });
}

class StaticDashboardData {
  /// Which games a screen works on: 'main', 'starline' or 'gali'.
  static String categoryOf(String id) => id.startsWith('Starline')
      ? 'starline'
      : id.startsWith('Galidesawar')
          ? 'gali'
          : 'main';

  static const List<SidebarItemData> sidebarItems = [
    SidebarItemData(title: 'Dashboard', icon: Bx.homeCircle),
    SidebarItemData(title: 'User Management', icon: Bx.userDetail),
    SidebarItemData(title: 'Declare Result', icon: Bx.bullseye),
    SidebarItemData(title: 'Winning Prediction', icon: Bx.bullseye),
    SidebarItemData(
      title: 'Report Management',
      icon: Bx.file,
      subItems: [
        SidebarSubItem('User Bid History'),
        SidebarSubItem('Customer Sell Report'),
        SidebarSubItem('Winning Report'),
        SidebarSubItem('Withdraw Report'),
        SidebarSubItem('Add Fund Report'),
        SidebarSubItem('Auto Deposit History'),
      ],
    ),
    SidebarItemData(
      title: 'Wallet Management',
      icon: Bx.wallet,
      subItems: [
        SidebarSubItem('Fund Request'),
        SidebarSubItem('Withdraw Request'),
        SidebarSubItem('Bid Revert'),
      ],
    ),
    SidebarItemData(
      title: 'Games Management',
      icon: Bx.bullseye,
      subItems: [
        SidebarSubItem('Game Name'),
        SidebarSubItem('Game Rates'),
        SidebarSubItem('Game Numbers'),
      ],
    ),
    SidebarItemData(
      title: 'Settings',
      icon: Bx.cog,
      subItems: [
        SidebarSubItem('Main Settings'),
        SidebarSubItem('Contact Settings'),
        SidebarSubItem('How To Play'),
        SidebarSubItem('Slider Images'),
        SidebarSubItem('Withdraw Days', 'Withdraw Day Option'),
      ],
    ),
    SidebarItemData(
      title: 'Notice Management',
      icon: Bx.cog,
      subItems: [
        SidebarSubItem('Notice List', 'Notice Management'),
        SidebarSubItem('Send Notification'),
      ],
    ),
    SidebarItemData(
      title: 'Starline Management',
      icon: Bx.file,
      subItems: [
        SidebarSubItem('Starline Game Name', 'Game Name'),
        SidebarSubItem('Starline Game Rates', 'Game Rates'),
        SidebarSubItem('Starline Bid History', 'Bid History'),
        SidebarSubItem('Starline Declare Result', 'Declare Result'),
        SidebarSubItem('Starline Winning Prediction', 'Winning Prediction'),
        SidebarSubItem('Starline Winning Report', 'Starline Winning report'),
        SidebarSubItem('Starline Bid Revert', 'Bid Revert'),
      ],
    ),
    SidebarItemData(
      title: 'Galidesawar',
      icon: Bx.file,
      subItems: [
        SidebarSubItem('Galidesawar Game Name', 'Game Name'),
        SidebarSubItem('Galidesawar Game Rates', 'Game Rates'),
        SidebarSubItem('Galidesawar Bid History', 'Bid History'),
        SidebarSubItem('Galidesawar Declare Result', 'Declare Result'),
        SidebarSubItem('Galidesawar Winning Prediction', 'Winning Prediction'),
        SidebarSubItem('Galidesawar Winning Report', 'Winning report'),
        SidebarSubItem('Galidesawar Bid Revert', 'Bid Revert'),
      ],
    ),
  ];
}
