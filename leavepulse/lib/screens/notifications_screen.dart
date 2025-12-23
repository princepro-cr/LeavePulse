import 'package:flutter/material.dart';
import 'package:leavepulse/utils/app_colors.dart';
import 'package:provider/provider.dart';
import 'package:leavepulse/models/notification_model.dart';
import 'package:leavepulse/provider/notification_provider.dart';
import 'package:leavepulse/models/employee.dart';

class NotificationsScreen extends StatefulWidget {
  final Employee employee;

  const NotificationsScreen({super.key, required this.employee});

  @override
  _NotificationsScreenState createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    _initializeNotificationProvider();
  }

  void _initializeNotificationProvider() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<NotificationProvider>(context, listen: false)
          .initialize(widget.employee.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFC),
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Consumer<NotificationProvider>(
        builder: (context, provider, child) {
          return Row(
            children: [
              const Text(
                'Notifications',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              if (provider.unreadCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    provider.unreadCount > 9 ? '9+' : provider.unreadCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 2,
      centerTitle: false,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.of(context).pop(),
      ),
      actions: [
        Consumer<NotificationProvider>(
          builder: (context, provider, child) {
            if (provider.unreadCount > 0) {
              return TextButton(
                onPressed: () => provider.markAllAsRead(),
                child: const Text(
                  'Mark All Read',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ],
    );
  }

  Widget _buildBody() {
    return Consumer<NotificationProvider>(
      builder: (context, provider, child) {
        if (provider.notifications.isEmpty) {
          return _buildEmptyState();
        }

        return _buildNotificationsList(provider);
      },
    );
  }

  Widget _buildNotificationsList(NotificationProvider provider) {
    return RefreshIndicator(
      onRefresh: () async => provider.refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: provider.notifications.length,
        itemBuilder: (context, index) {
          final notification = provider.notifications[index];
          return _buildNotificationCard(notification, provider);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.notifications_none,
            size: 80,
            color: Color(0xFFCBD5E0),
          ),
          const SizedBox(height: 16),
          const Text(
            'No Notifications',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Color(0xFF718096),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'You\'re all caught up!',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFFA0AEC0),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(NotificationModel notification, NotificationProvider provider) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: notification.isRead ? Colors.white : const Color(0xFFF0FFF4),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: _buildNotificationIcon(notification.type),
        title: _buildNotificationTitle(notification),
        subtitle: _buildNotificationSubtitle(notification),
        trailing: _buildUnreadIndicator(notification),
        onTap: () => _handleNotificationTap(notification, provider),
      ),
    );
  }

  Widget _buildNotificationTitle(NotificationModel notification) {
    return Text(
      notification.title,
      style: TextStyle(
        fontWeight: notification.isRead ? FontWeight.w500 : FontWeight.w700,
        color: const Color(0xFF2D3748),
        fontSize: 16,
      ),
    );
  }

  Widget _buildNotificationSubtitle(NotificationModel notification) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 4),
        Text(
          notification.message,
          style: const TextStyle(
            color: Color(0xFF718096),
            fontSize: 14,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),
        Text(
          _formatTimestamp(notification.timestamp),
          style: const TextStyle(
            color: Color(0xFFA0AEC0),
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildUnreadIndicator(NotificationModel notification) {
    return !notification.isRead
        ? Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF667EEA),
              shape: BoxShape.circle,
            ),
          )
        : const SizedBox.shrink();
  }

  Widget _buildNotificationIcon(String type) {
    final (IconData icon, Color color) = _getNotificationIconData(type);
    
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  (IconData, Color) _getNotificationIconData(String type) {
    switch (type) {
      case 'leave_approval':
        return (Icons.celebration, const Color(0xFF10B981));
      case 'leave_rejection':
        return (Icons.sentiment_dissatisfied, const Color(0xFFEF4444));
      case 'supervisor_approval':
        return (Icons.thumb_up, const Color(0xFF10B981));
      case 'supervisor_rejection':
        return (Icons.thumb_down, const Color(0xFFEF4444));
      case 'hod_approval':
        return (Icons.verified, const Color(0xFF10B981));
      case 'hod_rejection':
        return (Icons.cancel, const Color(0xFFEF4444));
      case 'leave_submission':
        return (Icons.pending_actions, const Color(0xFFED8936));
      default:
        return (Icons.info, const Color(0xFF667EEA));
    }
  }

  void _handleNotificationTap(NotificationModel notification, NotificationProvider provider) {
    if (!notification.isRead) {
      provider.markAsRead(notification.id);
    }
    _showNotificationDetails(notification);
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }

  void _showNotificationDetails(NotificationModel notification) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(notification.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                notification.message,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              Text(
                _formatDetailedTimestamp(notification.timestamp),
                style: const TextStyle(
                  color: Color(0xFF718096),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatDetailedTimestamp(DateTime timestamp) {
    return '${timestamp.day}/${timestamp.month}/${timestamp.year} at ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
  }
}