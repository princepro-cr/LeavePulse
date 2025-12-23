import 'package:cloud_firestore/cloud_firestore.dart';

class LeaveBalances {
  final String employeeId;
  final Map<String, int> balances;

  LeaveBalances({required this.employeeId, required this.balances});

  factory LeaveBalances.fromFirestore(DocumentSnapshot doc) {
    Map<String, int> b = {};
    if (doc.exists) {
      b['Annual'] = doc.get('Annual') ?? 0;
      b['Sick'] = doc.get('Sick') ?? 0;
      b['Maternity'] = doc.get('Maternity') ?? 0;
      b['Unpaid'] = doc.get('Unpaid') ?? 0;
    }
    return LeaveBalances(employeeId: doc.get('EmployeeId'), balances: b);
  }

  static Future<LeaveBalances> fetchForEmployee(String employeeId) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('leaveAssignments')
        .where('EmployeeId', isEqualTo: employeeId)
        .get();

    Map<String, int> result = {
      'Annual': 0,
      'Sick': 0,
      'Maternity': 0,
      'Unpaid': 0,
    };

    for (var doc in snapshot.docs) {
      // Use the fields directly
      result['Annual'] = doc.get('Annual') ?? 0;
      result['Sick'] = doc.get('Sick') ?? 0;
      result['Maternity'] = doc.get('Maternity') ?? 0;
      result['Unpaid'] = doc.get('Unpaid') ?? 0;
    }

    return LeaveBalances(employeeId: employeeId, balances: result);
  }
}
