import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

enum NotificationPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
}

/// Abstraction for querying and requesting OS notification permissions.
abstract class NotificationPermissionService {
  Future<NotificationPermissionStatus> checkStatus();
  Future<NotificationPermissionStatus> requestPermission();
  Future<bool> openSystemSettings();
}

class PermissionHandlerNotificationService
    implements NotificationPermissionService {
  const PermissionHandlerNotificationService();

  bool get _supportsRuntimePermission =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  @override
  Future<NotificationPermissionStatus> checkStatus() async {
    if (!_supportsRuntimePermission) {
      return NotificationPermissionStatus.granted;
    }
    try {
      final status = await Permission.notification.status;
      return _mapStatus(status);
    } on MissingPluginException {
      return NotificationPermissionStatus.granted;
    }
  }

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    if (!_supportsRuntimePermission) {
      return NotificationPermissionStatus.granted;
    }
    try {
      final status = await Permission.notification.request();
      return _mapStatus(status);
    } on MissingPluginException {
      return NotificationPermissionStatus.granted;
    }
  }

  @override
  Future<bool> openSystemSettings() async {
    try {
      return await openAppSettings();
    } on MissingPluginException {
      return false;
    }
  }

  NotificationPermissionStatus _mapStatus(PermissionStatus status) {
    if (status.isGranted || status.isProvisional) {
      return NotificationPermissionStatus.granted;
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return NotificationPermissionStatus.permanentlyDenied;
    }
    return NotificationPermissionStatus.denied;
  }
}
