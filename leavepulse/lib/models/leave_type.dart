class LeaveType {
  final String id;
  final String name;
  final int balance;

  LeaveType({
    required this.id,
    required this.name,
    required this.balance,
  });

  factory LeaveType.fromFirestore(Map<String, dynamic> data, String documentId) {
    return LeaveType(
      id: documentId,
      name: data['name'] ?? '',
      balance: data['balance'] ?? 0,
    );
  }
}
