import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String type;
  final DateTime timestamp;
  final String recipientId;
  final String leaveRequestId;
  final bool isRead;
  final Map<String, dynamic> data;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    required this.recipientId,
    required this.leaveRequestId,
    this.isRead = false,
    this.data = const {},
  });

  // Convert to Firestore format
  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'type': type,
      'timestamp': timestamp,
      'recipientId': recipientId,
      'leaveRequestId': leaveRequestId,
      'isRead': isRead,
      'data': data,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  // Create from Firestore document
  factory NotificationModel.fromFirestore(Map<String, dynamic> data, String id) {
    return NotificationModel(
      id: id,
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      type: data['type'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      recipientId: data['recipientId'] ?? '',
      leaveRequestId: data['leaveRequestId'] ?? '',
      isRead: data['isRead'] ?? false,
      data: Map<String, dynamic>.from(data['data'] ?? {}),
    );
  }

  // Get collection reference
  static CollectionReference get collection {
    return FirebaseFirestore.instance.collection('notifications');
  }

  // Save to Firestore
  Future<void> save() async {
    await collection.doc(id).set(toFirestore());
  }
}