import 'package:caresync_staff/app/app.dart';
import 'package:caresync_staff/app/config/app_config.dart';
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppConfig.assertValidReleaseConfig();
  runApp(const CareSyncStaffApp());
}
