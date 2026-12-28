import 'package:flutter/material.dart';

class SidebarItemData {
  final String title;
  final IconData icon;
  final List<String> subItems;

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
  static const List<SidebarItemData> sidebarItems = [
    SidebarItemData(title: 'Dashboard', icon: Icons.home_outlined),
    SidebarItemData(title: 'User Management', icon: Icons.person_search_outlined),
    SidebarItemData(title: 'Declare Result', icon: Icons.gps_fixed),
    SidebarItemData(title: 'Winning Prediction', icon: Icons.gps_fixed),
    SidebarItemData(
      title: 'Report Management',
      icon: Icons.description_outlined,
      subItems: [
        'User Bid History',
        'Customer Sell Report',
        'Winning Report',
        'Withdraw Report',
        'Add Fund Report',
        'Auto Deposit History',
      ],
    ),
    SidebarItemData(
      title: 'Wallet Management',
      icon: Icons.account_balance_wallet_outlined,
      subItems: [
        'Fund Request',
        'Withdraw Request',
        'Bid Revert',
      ],
    ),
    SidebarItemData(
      title: 'Games Management',
      icon: Icons.gps_fixed,
      subItems: [
        'Game Name',
        'Game Rates',
        'Game Numbers',
      ],
    ),
    SidebarItemData(
      title: 'Settings',
      icon: Icons.settings_outlined,
      subItems: [
        'Main Settings',
        'Contact Settings',
        'How To Play',
        'Slider Images',
        'Withdraw Days',
      ],
    ),
    SidebarItemData(
      title: 'Notice Management',
      icon: Icons.notifications_outlined,
      subItems: [
        'Send Notification',
        'Notice List',
      ],
    ),
    SidebarItemData(
      title: 'Galidesawar',
      icon: Icons.description_outlined,
      subItems: [
        'Galidesawar Game Name',
        'Galidesawar Game Rates',
        'Galidesawar Bid History',
        'Galidesawar Declare Result',
        'Galidesawar Winning Report',
      ],
    ),
  ];
}
