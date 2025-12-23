import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/employee.dart'; // Updated import

class FirebaseService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String employeesCollection = 'employees';

  // Get all employees
  static Future<List<Employee>> getAllEmployees() async { // Updated return type
    try {
      final querySnapshot = await _firestore
          .collection(employeesCollection)
          .orderBy('CreatedAt', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        return Employee.fromFirestore(doc.data(), doc.id); // Using Employee model
      }).toList();
    } catch (e) {
      print('Error getting employees: $e');
      throw Exception('Failed to fetch employees');
    }
  }

  // Get employee by ID
  static Future<Employee?> getEmployeeById(String employeeId) async { // Updated return type
    try {
      final docSnapshot = await _firestore
          .collection(employeesCollection)
          .doc(employeeId)
          .get();

      if (docSnapshot.exists) {
        return Employee.fromFirestore(docSnapshot.data()!, docSnapshot.id); // Using Employee model
      }
      return null;
    } catch (e) {
      print('Error getting employee: $e');
      throw Exception('Failed to fetch employee');
    }
  }

  // Get employees by role
  static Future<List<Employee>> getEmployeesByRole(String role) async { // Updated return type
    try {
      final querySnapshot = await _firestore
          .collection(employeesCollection)
          .where('Role', isEqualTo: role)
          .orderBy('CreatedAt', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        return Employee.fromFirestore(doc.data(), doc.id); // Using Employee model
      }).toList();
    } catch (e) {
      print('Error getting employees by role: $e');
      throw Exception('Failed to fetch employees by role');
    }
  }

  // Get employees by department
  static Future<List<Employee>> getEmployeesByDepartment(String department) async { // Updated return type
    try {
      final querySnapshot = await _firestore
          .collection(employeesCollection)
          .where('Department', isEqualTo: department)
          .orderBy('CreatedAt', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        return Employee.fromFirestore(doc.data(), doc.id); // Using Employee model
      }).toList();
    } catch (e) {
      print('Error getting employees by department: $e');
      throw Exception('Failed to fetch employees by department');
    }
  }

  

  // Update employee
  static Future<void> updateEmployee(Employee employee) async { // Updated parameter type
    try {
      await _firestore
          .collection(employeesCollection)
          .doc(employee.id)
          .update(employee.toFirestore());
    } catch (e) {
      if (kDebugMode) {
        print('Error updating employee: $e');
      }
      throw Exception('Failed to update employee');
    }
  }
 

  // Real-time stream of all employees
  static Stream<List<Employee>> getEmployeesStream() { // Updated return type
    return _firestore
        .collection(employeesCollection)
        .orderBy('CreatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Employee.fromFirestore(doc.data(), doc.id); // Using Employee model
      }).toList();
    });
  }

  // Real-time stream of employees by role
  static Stream<List<Employee>> getEmployeesByRoleStream(String role) { // Updated return type
    return _firestore
        .collection(employeesCollection)
        .where('Role', isEqualTo: role)
        .orderBy('CreatedAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Employee.fromFirestore(doc.data(), doc.id); // Using Employee model
      }).toList();
    });
  }
}