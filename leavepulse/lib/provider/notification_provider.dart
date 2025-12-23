import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:leavepulse/models/notification_model.dart';
import 'package:leavepulse/services/notification_service.dart';

class NotificationProvider with ChangeNotifier {
  List<NotificationModel> _notifications = [];
  int _unreadCount = 0;
  String? _currentEmployeeId;
  StreamSubscription? _notificationsSubscription;
  StreamSubscription? _unreadCountSubscription;

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get hasUnreadNotifications => _unreadCount > 0;

  // Initialize with employee ID
  void initialize(String employeeId) {
    print('🔔 Initializing NotificationProvider for employee: $employeeId');
    _currentEmployeeId = employeeId;
    _loadNotifications();
    _loadUnreadCount();
  }

  // Load notifications from Firestore
  void _loadNotifications() {
    if (_currentEmployeeId == null) return;

    _notificationsSubscription?.cancel();
    _notificationsSubscription = NotificationService.getNotificationsForEmployee(_currentEmployeeId!)
        .listen((notifications) {
      print('📱 Loaded ${notifications.length} notifications');
      _notifications = notifications;
      notifyListeners();
    }, onError: (error) {
      print('❌ Error loading notifications: $error');
      _notifications = [];
      notifyListeners();
    });
  }

  // Load unread count from Firestore
  void _loadUnreadCount() {
    if (_currentEmployeeId == null) return;

    _unreadCountSubscription?.cancel();
    _unreadCountSubscription = NotificationService.getUnreadCount(_currentEmployeeId!)
        .listen((count) {
      print('🔴 Unread count updated: $count');
      _unreadCount = count;
      notifyListeners();
    }, onError: (error) {
      print('❌ Error loading unread count: $error');
      _unreadCount = 0;
      notifyListeners();
    });
  }

  // Mark notification as read
  Future<void> markAsRead(String notificationId) async {
    await NotificationService.markAsRead(notificationId);
    // Refresh the count after marking as read
    _loadUnreadCount();
  }

  // Mark all notifications as read
  Future<void> markAllAsRead() async {
    if (_currentEmployeeId != null) {
      await NotificationService.markAllAsRead(_currentEmployeeId!);
      // Refresh the count after marking all as read
      _loadUnreadCount();
    }
  }

  // Refresh notifications
  void refresh() {
    if (_currentEmployeeId != null) {
      _loadNotifications();
      _loadUnreadCount();
    }
  }

  // Clear all data (for logout)
  void clear() {
    _notificationsSubscription?.cancel();
    _unreadCountSubscription?.cancel();
    _notifications.clear();
    _unreadCount = 0;
    _currentEmployeeId = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _notificationsSubscription?.cancel();
    _unreadCountSubscription?.cancel();
    super.dispose();
  }
}