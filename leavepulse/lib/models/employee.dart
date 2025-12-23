// models/employee.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Employee {
  final String id;
  final String email;
  final String role;
  final String department;
  final DateTime? createdAt;
  final String firstName;
  final String lastName;
  final String gender; // Add this field

  Employee({
    required this.id,
    required this.email,
    required this.role,
    required this.department,
    this.createdAt,
    required this.firstName,
    required this.lastName,
    required this.gender, // Add this parameter
  });

  // Factory method to create Employee from Firestore document
  factory Employee.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Employee(
      id: documentId,
      email: data['EmailAddress'] ?? '',
      role: data['Role'] ?? 'employee',
      department: data['Department'] ?? 'General',
      createdAt: data['CreatedAt'] != null 
          ? (data['CreatedAt'] as Timestamp).toDate()
          : null,
      firstName: data['FirstName'] ?? '',
      lastName: data['LastName'] ?? '',
      gender: data['Gender'] ?? 'male', // Default to male if not specified
    );
  }

  // Convert Employee to Map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'EmailAddress': email,
      'FirstName': firstName,
      'LastName': lastName,
      'Role': role,
      'Department': department,
      'Gender': gender, // Include gender
      'CreatedAt': createdAt ?? FieldValue.serverTimestamp(),
    };
  }

  // Helper methods to check gender
  bool get isMale => gender.toLowerCase() == 'male';
  bool get isFemale => gender.toLowerCase() == 'female';

  // Helper method to get Firestore collection reference
  static CollectionReference<Map<String, dynamic>> get collection {
    return FirebaseFirestore.instance.collection('employees');
  }

  // Helper method to get document reference
  DocumentReference<Map<String, dynamic>> get documentRef {
    return Employee.collection.doc(id);
  }

  // Method to save employee to Firestore
  Future<void> save() {
    return documentRef.set(toFirestore());
  }

  // Method to update employee in Firestore
  Future<void> update(Map<String, dynamic> updates) {
    return documentRef.update(updates);
  }

  // Static method to fetch employee by ID
  static Future<Employee?> getById(String id) async {
    final doc = await collection.doc(id).get();
    if (doc.exists) {
      return Employee.fromFirestore(doc.data()!, doc.id);
    }
    return null;
  }

  // Static method to fetch employee by email (for login)
  static Future<Employee?> getByEmail(String email) async {
    final query = await collection
        .where('EmailAddress', isEqualTo: email.toLowerCase())
        .limit(1)
        .get();
    
    if (query.docs.isNotEmpty) {
      final doc = query.docs.first;
      return Employee.fromFirestore(doc.data(), doc.id);
    }
    return null;
  }
}