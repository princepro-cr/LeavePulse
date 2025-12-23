import 'package:flutter/material.dart';
import 'package:leavepulse/utils/app_colors.dart';
import 'package:leavepulse/viewmodels/leave_history_viewmodel.dart.dart';
import 'package:provider/provider.dart';
import 'package:leavepulse/routes/app_router.dart';
import 'package:leavepulse/models/employee.dart';
import 'package:leavepulse/models/leave_request.dart';
import 'package:leavepulse/services/leave_service.dart';
import 'package:leavepulse/widgets/leave_request_card.dart';

 
class LeaveHistoryScreen extends StatefulWidget {
  final Employee employee;
  final List<LeaveRequest> leaveRequests;
  
  const LeaveHistoryScreen({
    Key? key, 
    required this.employee, 
    required this.leaveRequests
  }) : super(key: key);

  @override
  State<LeaveHistoryScreen> createState() => _LeaveHistoryScreenState();
}

class _LeaveHistoryScreenState extends State<LeaveHistoryScreen> {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => LeaveHistoryViewModel(
        employee: widget.employee,
        leaveRequests: widget.leaveRequests,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(
            'Leave History',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: false,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
          ),
        ),
        body: Consumer<LeaveHistoryViewModel>(
          builder: (context, viewModel, child) {
            return Column(
              children: [
                _buildSearchAndFilterSection(viewModel),
                
                // Results Count
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${viewModel.filteredHistory.length} request${viewModel.filteredHistory.length == 1 ? '' : 's'} found',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      if (viewModel.filteredHistory.isNotEmpty)
                        Text(
                          'Latest first',
                          style: TextStyle(
                            color: AppColors.neutral,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                
                // Leave Requests List
                Expanded(
                  child: viewModel.filteredHistory.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: () async {
                            await _refreshData(viewModel);
                          },
                          child: ListView.builder(
                            itemCount: viewModel.filteredHistory.length,
                            itemBuilder: (context, i) => Container(
                              margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              child: LeaveRequestCard(
                                request: viewModel.filteredHistory[i],
                                employee: widget.employee,
                                onTap: () {
                                  AppRoutes.pushNamed(
                                    context,
                                    AppRoutes.leaveDetails,
                                    arguments: {
                                      'request': viewModel.filteredHistory[i],
                                      'employee': widget.employee,
                                    },
                                  );
                                },
                                onCancel: viewModel.canCancelRequest(viewModel.filteredHistory[i])
                                    ? () => _showCancelDialog(viewModel.filteredHistory[i], viewModel)
                                    : null,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _refreshData(LeaveHistoryViewModel viewModel) async {
    try {
      final updatedRequests = await LeaveService.getAllLeaveRequests();
      viewModel.refreshData(updatedRequests);
    } catch (e) {
      print('Failed to refresh data: $e');
    }
  }

  Widget _buildSearchAndFilterSection(LeaveHistoryViewModel viewModel) {
    final isSupervisorOrHOD = widget.employee.role.toLowerCase() == 'supervisor' || 
                              widget.employee.role.toLowerCase() == 'hod';
    
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, AppColors.background],
          ),
        ),
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            // Search Bar
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: viewModel.searchController,
                decoration: InputDecoration(
                  hintText: 'Search by employee, leave type, or reason...',
                  hintStyle: TextStyle(color: AppColors.neutral),
                  prefixIcon: Icon(Icons.search, color: AppColors.primary),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  suffixIcon: viewModel.searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear, color: AppColors.neutral),
                          onPressed: () {
                            viewModel.searchController.clear();
                            viewModel.applyFilters();
                          },
                        )
                      : null,
                ),
                onChanged: (value) {
                  viewModel.applyFilters();
                },
              ),
            ),
            
            SizedBox(height: 16),
            
            // Status Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', viewModel.selectedStatus, viewModel.setSelectedStatus, viewModel, 'status'),
                  _buildFilterChip('Pending', viewModel.selectedStatus, viewModel.setSelectedStatus, viewModel, 'status'),
                  _buildFilterChip('Approved', viewModel.selectedStatus, viewModel.setSelectedStatus, viewModel, 'status'),
                  _buildFilterChip('Rejected', viewModel.selectedStatus, viewModel.setSelectedStatus, viewModel, 'status'),
                  _buildFilterChip('Cancelled', viewModel.selectedStatus, viewModel.setSelectedStatus, viewModel, 'status'),
                ],
              ),
            ),
            
            SizedBox(height: 12),
            
            // Leave Type Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', viewModel.selectedLeaveType, viewModel.setSelectedLeaveType, viewModel, 'leaveType'),
                  _buildFilterChip('Annual', viewModel.selectedLeaveType, viewModel.setSelectedLeaveType, viewModel, 'leaveType'),
                  _buildFilterChip('Sick', viewModel.selectedLeaveType, viewModel.setSelectedLeaveType, viewModel, 'leaveType'),
                  _buildFilterChip('Casual', viewModel.selectedLeaveType, viewModel.setSelectedLeaveType, viewModel, 'leaveType'),
                  _buildFilterChip('Maternity', viewModel.selectedLeaveType, viewModel.setSelectedLeaveType, viewModel, 'leaveType'),
                  _buildFilterChip('Paternity', viewModel.selectedLeaveType, viewModel.setSelectedLeaveType, viewModel, 'leaveType'),
                ],
              ),
            ),
            
            if (isSupervisorOrHOD) SizedBox(height: 12),
            
            // Approval Filter Chips for Supervisor/HOD
            if (isSupervisorOrHOD)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: viewModel.getApprovalFilterOptions().map((filter) {
                    return _buildFilterChip(filter, viewModel.selectedApprovalFilter, viewModel.setSelectedApprovalFilter, viewModel, 'approval');
                  }).toList(),
                ),
              ),
            
            SizedBox(height: 16),
            
            // Date Range and Clear Filters
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final DateTimeRange? picked = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                        currentDate: DateTime.now(),
                        saveText: 'Apply',
                      );
                      if (picked != null) {
                        viewModel.setDateRange(picked.start, picked.end);
                      }
                    },
                    icon: Icon(Icons.calendar_today, size: 16, color: AppColors.primary),
                    label: Text(
                      viewModel.selectedFromDate == null 
                          ? 'Select Date Range' 
                          : '${viewModel.formatDisplayDate(viewModel.selectedFromDate!)} - ${viewModel.formatDisplayDate(viewModel.selectedToDate!)}',
                      style: TextStyle(fontSize: 12, color: AppColors.primary),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                
                SizedBox(width: 12),
                
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 6,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: Icon(Icons.refresh, color: AppColors.error),
                    onPressed: viewModel.clearFilters,
                    tooltip: 'Clear All Filters',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String selectedValue, Function(String) onSelected, LeaveHistoryViewModel viewModel, String filterType) {
    final isSelected = selectedValue == label;
    final int count = viewModel.getFilterCount(label, filterType);
    final Color chipColor = viewModel.getFilterColor(label, filterType);
    
    return Container(
      margin: EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            if (count > 0) SizedBox(width: 4),
            if (count > 0)
              Container(
                padding: EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: chipColor.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  count.toString(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: chipColor,
                  ),
                ),
              ),
          ],
        ),
        selected: isSelected,
        onSelected: (selected) {
          onSelected(selected ? label : _getDefaultFilterValue(filterType));
        },
        backgroundColor: Colors.white,
        selectedColor: chipColor,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppColors.textPrimary,
        ),
        checkmarkColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        side: BorderSide(color: AppColors.border),
        elevation: 2,
        shadowColor: Colors.black12,
      ),
    );
  }

  String _getDefaultFilterValue(String filterType) {
    switch (filterType) {
      case 'status': return 'All';
      case 'leaveType': return 'All';
      case 'approval': return 'All';
      default: return 'All';
    }
  }

  /// Build empty state message based on role
  Widget _buildEmptyState() {
    String message;
    String subtitle;
    
    switch (widget.employee.role.toLowerCase()) {
      case 'employee':
        message = 'No Leave History';
        subtitle = 'You haven\'t applied for any leave yet';
        break;
      case 'supervisor':
      case 'hod':
        message = 'No Leave Requests';
        subtitle = 'No leave requests found in your department';
        break;
      default:
        message = 'No Leave History';
        subtitle = 'No leave requests found';
    }
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            color: Colors.grey.shade400,
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }

  /// Show cancel confirmation dialog
  void _showCancelDialog(LeaveRequest request, LeaveHistoryViewModel viewModel) {
    final currentContext = context;
    
    showDialog(
      context: currentContext,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Cancel Leave Request', style: TextStyle(color: Colors.red)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Are you sure you want to cancel this leave request?'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, color: Colors.orange.shade800, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${request.totalDays} days of ${request.leaveType} leave will be restored to your balance',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('No', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () async {
                try {
                  Navigator.pop(dialogContext);
                  
                  await LeaveService.cancelLeaveRequestWithBalanceRestore(request.id);
                  
                  if (currentContext.mounted) {
                    ScaffoldMessenger.of(currentContext).showSnackBar(
                      SnackBar(
                        content: Text('Leave request cancelled successfully! ${request.totalDays} days restored.'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                  
                  final updatedRequests = await LeaveService.getAllLeaveRequests();
                  viewModel.refreshData(updatedRequests);
                  
                } catch (e) {
                  if (currentContext.mounted) {
                    ScaffoldMessenger.of(currentContext).showSnackBar(
                      SnackBar(
                        content: Text('Failed to cancel request: $e'),
                        backgroundColor: Colors.red,
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                }
              },
              child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }
}