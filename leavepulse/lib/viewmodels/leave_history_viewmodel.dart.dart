import 'package:flutter/material.dart';
import 'package:leavepulse/models/employee.dart';
import 'package:leavepulse/models/leave_request.dart';
import 'package:leavepulse/utils/app_colors.dart';

class LeaveHistoryViewModel extends ChangeNotifier {
  final Employee employee;
  List<LeaveRequest> leaveRequests;
  
  List<LeaveRequest> _filteredHistory = [];
  final TextEditingController _searchController = TextEditingController();
  String _selectedStatus = 'All';
  String _selectedLeaveType = 'All';
  String _selectedApprovalFilter = 'All';
  DateTime? _selectedFromDate;
  DateTime? _selectedToDate;

  bool _isDisposed = false;

  LeaveHistoryViewModel({
    required this.employee,
    required this.leaveRequests,
  }) {
    _filteredHistory = _filterLeaveRequestsByRole();
    _searchController.addListener(_onSearchChanged);
  }

  // Getters
  List<LeaveRequest> get filteredHistory => _filteredHistory;
  TextEditingController get searchController => _searchController;
  String get selectedStatus => _selectedStatus;
  String get selectedLeaveType => _selectedLeaveType;
  String get selectedApprovalFilter => _selectedApprovalFilter;
  DateTime? get selectedFromDate => _selectedFromDate;
  DateTime? get selectedToDate => _selectedToDate;

  // Method to update leave requests
  void updateLeaveRequests(List<LeaveRequest> newRequests) {
    if (_isDisposed) return;
    leaveRequests = newRequests;
    _applyFilters();
  }

  // Force refresh that triggers UI update
  void refreshData(List<LeaveRequest> newRequests) {
    if (_isDisposed) return;
    leaveRequests = newRequests;
    _filteredHistory = _filterLeaveRequestsByRole();
    _applyFilters();
  }

  // Setters
  void setSelectedStatus(String value) {
    if (_isDisposed) return;
    _selectedStatus = value;
    _applyFilters();
  }

  void setSelectedLeaveType(String value) {
    if (_isDisposed) return;
    _selectedLeaveType = value;
    _applyFilters();
  }

  void setSelectedApprovalFilter(String value) {
    if (_isDisposed) return;
    _selectedApprovalFilter = value;
    _applyFilters();
  }

  void setDateRange(DateTime? fromDate, DateTime? toDate) {
    if (_isDisposed) return;
    _selectedFromDate = fromDate;
    _selectedToDate = toDate;
    _applyFilters();
  }

  void _onSearchChanged() {
    if (_isDisposed) return;
    _applyFilters();
  }

  // Public method to apply filters
  void applyFilters() {
    if (_isDisposed) return;
    _applyFilters();
  }

  void _applyFilters() {
    if (_isDisposed) return;
    
    // Start with role-based filtered requests
    List<LeaveRequest> filteredList = _filterLeaveRequestsByRole();
    
    // Apply search filter
    final searchText = _searchController.text.toLowerCase();
    if (searchText.isNotEmpty) {
      filteredList = filteredList.where((request) {
        return request.employeeName.toLowerCase().contains(searchText) ||
               request.leaveType.toLowerCase().contains(searchText) ||
               request.reason.toLowerCase().contains(searchText);
      }).toList();
    }
    
    // Apply status filter - USE THE MAIN STATUS FIELD (overall status)
    if (_selectedStatus != 'All') {
      filteredList = filteredList.where((request) {
        return request.status.toLowerCase() == _selectedStatus.toLowerCase();
      }).toList();
    }
    
    // Apply leave type filter
    if (_selectedLeaveType != 'All') {
      filteredList = filteredList.where((request) {
        return request.leaveType.toLowerCase() == _selectedLeaveType.toLowerCase();
      }).toList();
    }
    
    // Apply date range filter
    if (_selectedFromDate != null && _selectedToDate != null) {
      filteredList = filteredList.where((request) {
        return (request.startDate.isAfter(_selectedFromDate!.subtract(const Duration(days: 1))) && 
                request.endDate.isBefore(_selectedToDate!.add(const Duration(days: 1))));
      }).toList();
    }
    
    // Apply approval filter for Supervisor/HOD
    if (_selectedApprovalFilter != 'All') {
      filteredList = filteredList.where((request) {
        return _getApprovalFilterMatch(request);
      }).toList();
    }
    
    _filteredHistory = filteredList;
    
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  bool _getApprovalFilterMatch(LeaveRequest request) {
    switch (_selectedApprovalFilter) {
      case 'All':
        return true;
      case 'Pending My Approval':
        return _needsMyApproval(request);
      case 'Approved By Me':
        return _wasApprovedByMe(request);
      case 'Rejected By Me':
        return _wasRejectedByMe(request);
      case 'Pending Both':
        return _needsBothApprovals(request);
      case 'Pending Supervisor':
        return _needsSupervisorApproval(request);
      case 'Pending HOD':
        return _needsHODApproval(request);
      default:
        return true;
    }
  }

  bool _needsMyApproval(LeaveRequest request) {
    if (employee.role.toLowerCase() == 'supervisor') {
      return (request.supervisorApproval?.toLowerCase() == 'pending' || request.supervisorApproval == null);
    } else if (employee.role.toLowerCase() == 'hod') {
      return (request.hodApproval?.toLowerCase() == 'pending' || request.hodApproval == null);
    }
    return false;
  }

  bool _wasApprovedByMe(LeaveRequest request) {
    if (employee.role.toLowerCase() == 'supervisor') {
      return request.supervisorApproval?.toLowerCase() == 'approved';
    } else if (employee.role.toLowerCase() == 'hod') {
      return request.hodApproval?.toLowerCase() == 'approved';
    }
    return false;
  }

  bool _wasRejectedByMe(LeaveRequest request) {
    if (employee.role.toLowerCase() == 'supervisor') {
      return request.supervisorApproval?.toLowerCase() == 'rejected';
    } else if (employee.role.toLowerCase() == 'hod') {
      return request.hodApproval?.toLowerCase() == 'rejected';
    }
    return false;
  }

  bool _needsBothApprovals(LeaveRequest request) {
    final supervisorStatus = request.supervisorApproval?.toLowerCase();
    final hodStatus = request.hodApproval?.toLowerCase();
    
    return (supervisorStatus == 'pending' || supervisorStatus == null) &&
           (hodStatus == 'pending' || hodStatus == null);
  }

  bool _needsSupervisorApproval(LeaveRequest request) {
    final supervisorStatus = request.supervisorApproval?.toLowerCase();
    final hodStatus = request.hodApproval?.toLowerCase();
    
    return (supervisorStatus == 'pending' || supervisorStatus == null) &&
           (hodStatus == 'approved');
  }

  bool _needsHODApproval(LeaveRequest request) {
    final supervisorStatus = request.supervisorApproval?.toLowerCase();
    final hodStatus = request.hodApproval?.toLowerCase();
    
    return (supervisorStatus == 'approved') &&
           (hodStatus == 'pending' || hodStatus == null);
  }

  void clearFilters() {
    if (_isDisposed) return;
    _searchController.clear();
    _selectedStatus = 'All';
    _selectedLeaveType = 'All';
    _selectedApprovalFilter = 'All';
    _selectedFromDate = null;
    _selectedToDate = null;
    _filteredHistory = _filterLeaveRequestsByRole();
    notifyListeners();
  }

  /// Filter leave requests based on user role
  List<LeaveRequest> _filterLeaveRequestsByRole() {
    final role = employee.role.toLowerCase();
    switch (role) {
      case 'employee':
        return leaveRequests
            .where((r) => r.employeeId == employee.id)
            .toList();
      
      case 'supervisor':
      case 'hod':
        return leaveRequests
            .where((r) => r.department == employee.department)
            .toList();
      
      case 'hr':
      case 'admin':
        return leaveRequests;
      
      default:
        return leaveRequests
            .where((r) => r.employeeId == employee.id)
            .toList();
    }
  }

  /// Check if the current user can cancel this request
  bool canCancelRequest(LeaveRequest request) {
    if (employee.role.toLowerCase() == 'employee') {
      return request.employeeId == employee.id && request.canCancel;
    }
    return false;
  }

  List<String> getApprovalFilterOptions() {
    final role = employee.role.toLowerCase();
    if (role == 'supervisor') {
      return [
        'All',
        'Pending My Approval',
        'Approved By Me',
        'Rejected By Me',
        'Pending Both',
        'Pending HOD'
      ];
    } else if (role == 'hod') {
      return [
        'All',
        'Pending My Approval',
        'Approved By Me',
        'Rejected By Me',
        'Pending Both',
        'Pending Supervisor'
      ];
    }
    return ['All'];
  }

  int getFilterCount(String filter, String filterType) {
    final requests = _filterLeaveRequestsByRole();

    switch (filterType) {
      case 'status':
        switch (filter) {
          case 'All':
            return requests.length;
          case 'Pending':
            return requests.where((r) => r.status.toLowerCase() == 'pending').length;
          case 'Approved':
            return requests.where((r) => r.status.toLowerCase() == 'approved').length;
          case 'Rejected':
            return requests.where((r) => r.status.toLowerCase() == 'rejected').length;
          case 'Cancelled':
            return requests.where((r) => r.status.toLowerCase() == 'cancelled').length;
          default:
            return 0;
        }
      
      case 'leaveType':
        switch (filter) {
          case 'All':
            return requests.length;
          case 'Annual':
            return requests.where((r) => r.leaveType.toLowerCase() == 'annual').length;
          case 'Sick':
            return requests.where((r) => r.leaveType.toLowerCase() == 'sick').length;
          case 'Casual':
            return requests.where((r) => r.leaveType.toLowerCase() == 'casual').length;
          case 'Maternity':
            return requests.where((r) => r.leaveType.toLowerCase() == 'maternity').length;
          case 'Paternity':
            return requests.where((r) => r.leaveType.toLowerCase() == 'paternity').length;
          default:
            return 0;
        }
      
      case 'approval':
        switch (filter) {
          case 'All':
            return requests.length;
          case 'Pending My Approval':
            return requests.where((r) => _needsMyApproval(r)).length;
          case 'Approved By Me':
            return requests.where((r) => _wasApprovedByMe(r)).length;
          case 'Rejected By Me':
            return requests.where((r) => _wasRejectedByMe(r)).length;
          case 'Pending Both':
            return requests.where((r) => _needsBothApprovals(r)).length;
          case 'Pending Supervisor':
            return requests.where((r) => _needsSupervisorApproval(r)).length;
          case 'Pending HOD':
            return requests.where((r) => _needsHODApproval(r)).length;
          default:
            return 0;
        }
      
      default:
        return 0;
    }
  }

  Color getFilterColor(String filter, String filterType) {
    switch (filterType) {
      case 'status':
        switch (filter) {
          case 'Pending':
            return AppColors.warning;
          case 'Approved':
            return AppColors.success;
          case 'Rejected':
          case 'Cancelled':
            return AppColors.error;
          default:
            return AppColors.primary;
        }
      
      case 'leaveType':
        switch (filter) {
          case 'Annual':
            return AppColors.leaveAnnual;
          case 'Sick':
            return AppColors.leaveSick;
          case 'Casual':
            return AppColors.leaveCasual;
          case 'Maternity':
            return AppColors.leaveMaternity;
          case 'Paternity':
            return AppColors.leavePaternity;
          default:
            return AppColors.primary;
        }
      
      case 'approval':
        return AppColors.primary;
      
      default:
        return AppColors.primary;
    }
  }

  String formatDisplayDate(DateTime date) {
    return '${date.day} ${_getMonthAbbreviation(date.month)}';
  }

  String _getMonthAbbreviation(int month) {
    const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    return months[month - 1];
  }

  @override
  void dispose() {
    _isDisposed = true;
    _searchController.dispose();
    super.dispose();
  }
}