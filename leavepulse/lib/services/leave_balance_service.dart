// services/leave_balance_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:leavepulse/models/leave_request.dart';

class LeaveBalanceService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String collectionName = 'leaveAssignments';

  // 🔧 NEW METHOD: Fix EmployeeId mismatch
  static Future<void> fixEmployeeIdMismatch(
    String correctEmployeeId,
    String employeeName, 
    String department
  ) async {
    try {
      print('🔧 FIXING EmployeeId mismatch...');
      print('👤 Employee: $employeeName');
      print('🏢 Department: $department');
      print('🆔 Correct EmployeeId: $correctEmployeeId');

      // Find document by Name/Department
      final querySnapshot = await _firestore
          .collection(collectionName)
          .where('EmployeeName', isEqualTo: employeeName)
          .where('Department', isEqualTo: department)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        final data = doc.data();
        final currentEmployeeId = data['EmployeeId'];
        
        print('📋 Found document: ${doc.id}');
        print('📋 Current EmployeeId in record: $currentEmployeeId');
        print('📋 Your EmployeeId: $correctEmployeeId');

        if (currentEmployeeId != correctEmployeeId) {
          print('🔄 UPDATING EmployeeId from $currentEmployeeId to $correctEmployeeId');
          
          await doc.reference.update({
            'EmployeeId': correctEmployeeId,
            'LastUpdated': FieldValue.serverTimestamp(),
          });
          
          print('✅ EmployeeId updated successfully!');
          print('🎉 EmployeeId mismatch FIXED!');
        } else {
          print('✅ EmployeeId already correct - no update needed');
        }
      } else {
        print('⚠️ No balance record found for $employeeName in $department');
      }
    } catch (e) {
      print('❌ Error fixing EmployeeId: $e');
    }
  }

  // Get leave balances for an employee with multiple fallback methods
  static Future<Map<String, int>> getBalances(String employeeId, String employeeName, String department) async {
    try {
      print('🔄 Getting balances for employee: $employeeId');
      print('👤 Employee Name: $employeeName');
      print('🏢 Department: $department');

      // 🔧 FIRST: Fix EmployeeId mismatch if needed
      await fixEmployeeIdMismatch(employeeId, employeeName, department);

      // Method 1: Try by EmployeeId first (should work after fix)
      try {
        final queryById = await _firestore
            .collection(collectionName)
            .where('EmployeeId', isEqualTo: employeeId)
            .limit(1)
            .get();

        if (queryById.docs.isNotEmpty) {
          final doc = queryById.docs.first;
          final data = doc.data();
          print('✅ Found balance document by EmployeeId: $employeeId');
          return _extractBalancesFromData(data);
        }
      } catch (e) {
        print('⚠️ Method 1 (EmployeeId) failed: $e');
      }

      // Method 2: Try by EmployeeName and Department
      try {
        final queryByName = await _firestore
            .collection(collectionName)
            .where('EmployeeName', isEqualTo: employeeName)
            .where('Department', isEqualTo: department)
            .limit(1)
            .get();

        if (queryByName.docs.isNotEmpty) {
          final doc = queryByName.docs.first;
          final data = doc.data();
          final foundEmployeeId = data['EmployeeId'];
          print('✅ Found balance document by Name/Department');
          print('📋 Actual EmployeeId in record: $foundEmployeeId');
          print('📋 Your EmployeeId: $employeeId');
          
          // 🔧 Auto-fix the EmployeeId
          if (foundEmployeeId != employeeId) {
            print('🔄 Auto-fixing EmployeeId mismatch...');
            await doc.reference.update({
              'EmployeeId': employeeId,
              'LastUpdated': FieldValue.serverTimestamp(),
            });
          }
          
          return _extractBalancesFromData(data);
        }
      } catch (e) {
        print('⚠️ Method 2 (Name/Department) failed: $e');
      }

      // Method 3: Try by EmployeeName only
      try {
        final queryByNameOnly = await _firestore
            .collection(collectionName)
            .where('EmployeeName', isEqualTo: employeeName)
            .limit(1)
            .get();

        if (queryByNameOnly.docs.isNotEmpty) {
          final doc = queryByNameOnly.docs.first;
          final data = doc.data();
          final foundEmployeeId = data['EmployeeId'];
          final foundDepartment = data['Department'];
          print('✅ Found balance document by Name only');
          print('📋 Actual EmployeeId: $foundEmployeeId, Department: $foundDepartment');
          return _extractBalancesFromData(data);
        }
      } catch (e) {
        print('⚠️ Method 3 (Name only) failed: $e');
      }

      // Method 4: Get all and find the best match
      try {
        final allDocs = await _firestore.collection(collectionName).get();
        print('🔍 Searching through all ${allDocs.docs.length} documents...');

        for (var doc in allDocs.docs) {
          final data = doc.data();
          final recordEmployeeName = data['EmployeeName']?.toString() ?? '';
          final recordDepartment = data['Department']?.toString() ?? '';
          final recordEmployeeId = data['EmployeeId']?.toString() ?? '';

          // Check for exact match
          if (recordEmployeeName == employeeName && recordDepartment == department) {
            print('🎯 Exact match found!');
            print('📋 Document ID: ${doc.id}');
            print('📋 EmployeeId in record: $recordEmployeeId');
            
            // 🔧 Auto-fix the EmployeeId
            if (recordEmployeeId != employeeId) {
              print('🔄 Auto-fixing EmployeeId mismatch...');
              await doc.reference.update({
                'EmployeeId': employeeId,
                'LastUpdated': FieldValue.serverTimestamp(),
              });
            }
            
            return _extractBalancesFromData(data);
          }
        }

        // If no exact match, try partial match
        for (var doc in allDocs.docs) {
          final data = doc.data();
          final recordEmployeeName = data['EmployeeName']?.toString() ?? '';
          
          if (recordEmployeeName == employeeName) {
            print('🎯 Partial match by name found!');
            print('📋 Document ID: ${doc.id}');
            print('📋 EmployeeId in record: ${data['EmployeeId']}');
            print('📋 Department in record: ${data['Department']}');
            return _extractBalancesFromData(data);
          }
        }
      } catch (e) {
        print('⚠️ Method 4 (Manual search) failed: $e');
      }

      throw Exception('No leave balance record found for $employeeName in $department department. Please contact HR to assign leave balances.');
      
    } catch (e) {
      print('❌ All methods failed to fetch leave balances: $e');
      throw Exception('Failed to fetch leave balances: $e');
    }
  }

  // Extract balances from Firestore data
  static Map<String, int> _extractBalancesFromData(Map<String, dynamic> data) {
    final balances = {
      'Annual': (data['Annual'] as int?) ?? 0,
      'Sick': (data['Sick'] as int?) ?? 0,
      'Casual': (data['Casual'] as int?) ?? 0,
      'Unpaid': (data['Unpaid'] as int?) ?? 0,
      'Maternity': (data['Maternity'] as int?) ?? 0,
      'Paternity': (data['Paternity'] as int?) ?? 0,
    };
    
    print('📊 Balances extracted: $balances');
    return balances;
  }

  /// 💰 DEDUCT LEAVE BALANCE: Deduct days when applying for leave
  static Future<void> deductLeaveBalance(
    String employeeId,
    String employeeName,
    String department,
    String leaveType,
    int daysToDeduct,
  ) async {
    try {
      print('💰 STARTING DEDUCTION PROCESS');
      print('👤 Employee: $employeeName ($employeeId)');
      print('🏢 Department: $department');
      print('📝 Leave Type: $leaveType, Days: $daysToDeduct');

      // 🔧 FIRST: Fix EmployeeId mismatch if needed
      await fixEmployeeIdMismatch(employeeId, employeeName, department);

      // Find the document using multiple methods
      DocumentReference? docRef;
      Map<String, dynamic>? data;

      // Method 1: Try by EmployeeId (should work after fix)
      var querySnapshot = await _firestore
          .collection(collectionName)
          .where('EmployeeId', isEqualTo: employeeId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        docRef = querySnapshot.docs.first.reference;
        data = querySnapshot.docs.first.data();
        print('✅ Found document by EmployeeId');
      } else {
        // Method 2: Try by Name and Department
        querySnapshot = await _firestore
            .collection(collectionName)
            .where('EmployeeName', isEqualTo: employeeName)
            .where('Department', isEqualTo: department)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          docRef = querySnapshot.docs.first.reference;
          data = querySnapshot.docs.first.data();
          print('✅ Found document by Name/Department');
          print('📋 Actual EmployeeId in record: ${data['EmployeeId']}');
          
          // 🔧 Auto-fix the EmployeeId
          if (data['EmployeeId'] != employeeId) {
            print('🔄 Auto-fixing EmployeeId before deduction...');
            await docRef.update({
              'EmployeeId': employeeId,
              'LastUpdated': FieldValue.serverTimestamp(),
            });
          }
        } else {
          // Method 3: Try by Name only
          querySnapshot = await _firestore
              .collection(collectionName)
              .where('EmployeeName', isEqualTo: employeeName)
              .limit(1)
              .get();

          if (querySnapshot.docs.isNotEmpty) {
            docRef = querySnapshot.docs.first.reference;
            data = querySnapshot.docs.first.data();
            print('✅ Found document by Name only');
            print('📋 Actual EmployeeId: ${data['EmployeeId']}, Department: ${data['Department']}');
          }
        }
      }

      if (docRef == null || data == null) {
        throw Exception('No leave balance record found for $employeeName in $department department. Please contact HR to assign leave balances.');
      }

      print('📋 Document ID: ${docRef.id}');
      print('📋 Document data: $data');
      
      // Use the exact field name from your collection
      final fieldName = leaveType;
      
      print('🔍 Checking for field: $fieldName');
      
      if (!data.containsKey(fieldName)) {
        print('❌ Field "$fieldName" not found in document');
        print('📋 Available fields: ${data.keys}');
        throw Exception('Leave type "$leaveType" not found in your balance record. Available types: ${data.keys.where((key) => key != 'EmployeeId' && key != 'LastUpdated' && key != 'AssignedBy' && key != 'AssignedDate' && key != 'Department' && key != 'EmployeeName' && key != 'Year').join(', ')}');
      }
      
      final currentBalance = (data[fieldName] as int?) ?? 0;
      print('📊 Current balance for $leaveType: $currentBalance');
      
      // Check if sufficient balance exists
      if (currentBalance < daysToDeduct) {
        throw Exception('Insufficient leave balance. Available: $currentBalance, Requested: $daysToDeduct');
      }
      
      final newBalance = currentBalance - daysToDeduct;

      print('📊 Balance update: $currentBalance - $daysToDeduct = $newBalance');
      print('📝 Updating field: $fieldName to $newBalance');

      await docRef.update({
        fieldName: newBalance,
        'LastUpdated': FieldValue.serverTimestamp(),
      });

      print('✅ SUCCESS: Deducted $daysToDeduct days of $leaveType leave');
      print('✅ New balance for $leaveType: $newBalance');
      
    } catch (e) {
      print('❌ ERROR in deductLeaveBalance: $e');
      print('❌ Stack trace: ${e.toString()}');
      throw Exception('Failed to update leave balance: ${e.toString()}');
    }
  }

  /// 🔄 RESTORE LEAVE BALANCE: Restore days when leave is cancelled/rejected
  static Future<void> restoreLeaveBalance(
    String employeeId,
    String employeeName,
    String department,
    String leaveType,
    int daysToRestore,
  ) async {
    try {
      print('🔄 Restoring $daysToRestore days of $leaveType leave');
      print('👤 Employee: $employeeName ($employeeId)');

      // 🔧 FIRST: Fix EmployeeId mismatch if needed
      await fixEmployeeIdMismatch(employeeId, employeeName, department);

      // Find the document using multiple methods
      DocumentReference? docRef;

      // Try by EmployeeId first (should work after fix)
      var querySnapshot = await _firestore
          .collection(collectionName)
          .where('EmployeeId', isEqualTo: employeeId)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        docRef = querySnapshot.docs.first.reference;
        print('✅ Found document by EmployeeId for restoration');
      } else {
        // Try by Name and Department
        querySnapshot = await _firestore
            .collection(collectionName)
            .where('EmployeeName', isEqualTo: employeeName)
            .where('Department', isEqualTo: department)
            .limit(1)
            .get();

        if (querySnapshot.docs.isNotEmpty) {
          docRef = querySnapshot.docs.first.reference;
          print('✅ Found document by Name/Department for restoration');
        }
      }

      if (docRef == null) {
        throw Exception('No leave balance record found for this employee. Cannot restore balance.');
      }

      final doc = await docRef.get();
      final data = doc.data() as Map<String, dynamic>? ?? {};
      
      final currentBalance = (data[leaveType] as int?) ?? 0;
      final newBalance = currentBalance + daysToRestore;

      print('📊 Balance before: $currentBalance, After restoration: $newBalance');

      await docRef.update({
        leaveType: newBalance,
        'LastUpdated': FieldValue.serverTimestamp(),
      });

      print('✅ Successfully restored $daysToRestore days of $leaveType leave');
      
    } catch (e) {
      print('❌ Error restoring leave balance: $e');
      throw Exception('Failed to restore leave balance: $e');
    }
  }

  /// 🔄 RESTORE BALANCE FROM LEAVE REQUEST: Convenience method
  static Future<void> restoreBalanceFromLeaveRequest(LeaveRequest request) async {
    try {
      // Only restore if the request was previously approved or pending
      // and is now being cancelled or rejected
      if (request.totalDays > 0) {
        await restoreLeaveBalance(
          request.employeeId,
          request.employeeName,
          request.department,
          request.leaveType,
          request.totalDays,
        );
      }
    } catch (e) {
      print('❌ Error restoring balance from leave request: $e');
      rethrow;
    }
  }

  // Debug method to check all documents in the collection
  static Future<void> debugAllLeaveAssignments() async {
    try {
      print('🔍 DEBUG: Checking ALL leave assignments...');
      final querySnapshot = await _firestore.collection(collectionName).get();

      print('📋 Total documents in leaveAssignments: ${querySnapshot.docs.length}');
      
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        print('┌─ Document ID: ${doc.id}');
        print('├─ EmployeeId: ${data['EmployeeId']}');
        print('├─ EmployeeName: ${data['EmployeeName']}');
        print('├─ Department: ${data['Department']}');
        print('├─ Annual: ${data['Annual']}');
        print('├─ Sick: ${data['Sick']}');
        print('├─ Casual: ${data['Casual']}');
        print('├─ Maternity: ${data['Maternity']}');
        print('├─ Paternity: ${data['Paternity']}');
        print('└─ Unpaid: ${data['Unpaid']}');
        print('');
      }
    } catch (e) {
      print('❌ Error debugging leave assignments: $e');
    }
  }

  // Debug method for specific employee
  static Future<void> debugEmployeeBalance(String employeeId, String employeeName, String department) async {
    try {
      print('🔍 DEBUG: Checking balance for specific employee...');
      print('👤 EmployeeId: $employeeId');
      print('👤 EmployeeName: $employeeName');
      print('🏢 Department: $department');
      
      await debugAllLeaveAssignments();
      
      // Try to find the record
      final balances = await getBalances(employeeId, employeeName, department);
      print('✅ Found balances: $balances');
    } catch (e) {
      print('❌ Debug failed: $e');
    }
  }
}