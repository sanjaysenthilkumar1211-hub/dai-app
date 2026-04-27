import 'package:flutter/services.dart';

import '../models/usage_event.dart';

/// Thin wrapper around the Android MethodChannel bridge.
class UsageChannelService {
  static const _channel = MethodChannel('com.dai.app/usage');

  /// Fetch foreground events for the last [hours] hours.
  Future<List<UsageEvent>> getUsageEvents({int hours = 24}) async {
    try {
      final List<dynamic> raw =
          await _channel.invokeMethod('getUsageStats', {'hours': hours});
      return raw
          .map((e) => UsageEvent.fromMap(Map<dynamic, dynamic>.from(e as Map)))
          .toList();
    } on PlatformException {
      return [];
    }
  }

  /// Whether the user has granted Usage Access.
  Future<bool> isPermissionGranted() async {
    try {
      return await _channel.invokeMethod('isPermissionGranted') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Open the system Usage Access settings screen.
  Future<void> openUsageSettings() async {
    try {
      await _channel.invokeMethod('openUsageSettings');
    } on PlatformException {
      // ignored
    }
  }

  /// Get screen‑unlock count for the last hour (native).
  Future<int> getUnlockCount() async {
    try {
      return await _channel.invokeMethod('getUnlockCount') ?? 0;
    } on PlatformException {
      return 0;
    }
  }

  /// Get notification event count for the last hour (native).
  Future<int> getNotificationCount() async {
    try {
      return await _channel.invokeMethod('getNotificationCount') ?? 0;
    } on PlatformException {
      return 0;
    }
  }

  /// Get phantom unlock count (unlocks with no notification, no app used).
  Future<int> getPhantomUnlockCount() async {
    try {
      return await _channel.invokeMethod('getPhantomUnlockCount') ?? 0;
    } on PlatformException {
      return 0;
    }
  }

  /// Get estimated daily screen time in minutes.
  Future<double> getDailyScreenTimeMinutes() async {
    try {
      final result =
          await _channel.invokeMethod('getDailyScreenTimeMinutes');
      return (result as num?)?.toDouble() ?? 0;
    } on PlatformException {
      return 0;
    }
  }
}
