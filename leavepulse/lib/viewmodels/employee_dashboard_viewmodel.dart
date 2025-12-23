import 'package:flutter/material.dart';
import '../models/employee.dart';
import '../models/leave_request.dart';
import '../services/leave_service.dart';
import '../services/leave_balance_service.dart';

class EmployeeDashboardViewModel with ChangeNotifier {
  final Employee employee;

  List<LeaveRequest> _leaveRequests = [];
  bool _isLoading = true;
  String _error = '';
  Map<String, int> _leaveBalances = {};
  String _balanceDebugInfo = '';

  EmployeeDashboardViewModel(this.employee) {
    _loadLeaveRequests();
    _loadLeaveBalances();
  }

  List<LeaveRequest> get leaveRequests => _leaveRequests;
  bool get isLoading => _isLoading;
  String get error => _error;
  Map<String, int> get leaveBalances => _leaveBalances;
  String get balanceDebugInfo => _balanceDebugInfo;

  Future<void> _loadLeaveRequests() async {
    _isLoading = true;
    _error = '';
    notifyListeners();

    try {
      final requests = await LeaveService.getAllLeaveRequests();
      _leaveRequests = requests;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Failed to load leave requests: $e';
      _isLoading = false;
      notifyListeners();
      print('Error loading leave requests: $e');
    }
  }

  Future<void> _loadLeaveBalances() async {
    try {
      print('🔄 Loading leave balances for employee: ${employee.id}');
      print('🔄 Employee name: ${employee.firstName} ${employee.lastName}');
      print('🔄 Department: ${employee.department}');
      
      await LeaveBalanceService.debugAllLeaveAssignments();
      
      final balances = await LeaveBalanceService.getBalances(
        employee.id,
        '${employee.firstName} ${employee.lastName}',
        employee.department,
      );
      _leaveBalances = balances;
      
      print('✅ Balances loaded successfully: $_leaveBalances');
      _balanceDebugInfo = 'Balances loaded successfully: $_leaveBalances';
      notifyListeners();
    } catch (e) {
      print('❌ Error loading leave balances: $e');
      _balanceDebugInfo = 'Error: $e';
      
      _leaveBalances = {
        'Annual': 0,
        'Sick': 0,
        'Casual': 0,
        'Unpaid': 0,
        'Maternity': 0,
        'Paternity': 0,
      };
      notifyListeners();
    }
  }

  Future<void> loadLeaveRequests() async {
    await _loadLeaveRequests();
  }

  Future<void> loadLeaveBalances() async {
    await _loadLeaveBalances();
  }
}