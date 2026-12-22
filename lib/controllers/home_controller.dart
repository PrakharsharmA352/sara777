import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HomeController extends GetxController {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final tabIndex = 2.obs;
  void changeTab(int i) => tabIndex.value = i;
  void openDrawer() => scaffoldKey.currentState?.openDrawer();
}
