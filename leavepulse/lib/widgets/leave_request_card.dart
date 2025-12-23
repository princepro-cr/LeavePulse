import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/leave_request.dart';
import '../models/employee.dart';

class LeaveRequestCard extends StatelessWidget {
  final LeaveRequest request;
  final Employee employee;
  final VoidCallback onTap;
  final VoidCallback? onCancel;

  const LeaveRequestCard({
    super.key,
    required this.request,
    required this.employee,
    required this.onTap,
    this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => LeaveRequestCardProvider(request, employee),
      child: Consumer<LeaveRequestCardProvider>(
        builder: (context, provider, child) {
          return Card(
            margin: EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header row with leave type and status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Icon(
                                provider.leaveTypeIcon,
                                color: provider.leaveTypeColor,
                                size: 20,
                              ),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${request.leaveType} Leave',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[800],
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8),
                        provider.statusChip,
                      ],
                    ),
                    
                    SizedBox(height: 12),
                    
                    // Date range
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                        SizedBox(width: 6),
                        Text(
                          provider.formattedDateRange,
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    
                    SizedBox(height: 6),
                    
                    // Total days
                    Row(
                      children: [
                        Icon(Icons.timelapse, size: 16, color: Colors.grey[600]),
                        SizedBox(width: 6),
                        Text(
                          provider.formattedDays,
                          style: TextStyle(
                            color: Colors.grey[700],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    
                    SizedBox(height: 6),
                    
                    // Employee name and department
                    Row(
                      children: [
                        Icon(Icons.person, size: 16, color: Colors.grey[600]),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            provider.employeeInfo,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 13,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    
                    SizedBox(height: 8),
                    
                    // Footer with attachment and action buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Attachment indicator
                        provider.attachmentIndicator,
                        
                        // Action buttons
                        if (onCancel != null && request.canCancel)
                          InkWell(
                            onTap: onCancel,
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: Colors.red.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.cancel, size: 14, color: Colors.red),
                                  SizedBox(width: 4),
                                  Text(
                                    'Cancel',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.red,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    
                    // Approval status for supervisors/HODs
                    if (employee.role != 'employee')
                      Column(
                        children: [
                          SizedBox(height: 8),
                          provider.approvalStatus,
                        ],
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class LeaveRequestCardProvider with ChangeNotifier {
  final LeaveRequest request;
  final Employee employee;

  LeaveRequestCardProvider(this.request, this.employee);

  // Computed properties for better performance
  String get formattedDateRange {
    return '${_formatDate(request.startDate)} - ${_formatDate(request.endDate)}';
  }

  String get formattedDays {
    return '${request.totalDays} day${request.totalDays != 1 ? 's' : ''}';
  }

  String get employeeInfo {
    return '${request.employeeName} • ${request.department}';
  }

  IconData get leaveTypeIcon {
    switch (request.leaveType.toLowerCase()) {
      case 'annual':
        return Icons.beach_access;
      case 'sick':
        return Icons.medical_services;
      case 'casual':
        return Icons.self_improvement;
      case 'maternity':
        return Icons.family_restroom;
      case 'paternity':
        return Icons.people;
      case 'unpaid':
        return Icons.money_off;
      default:
        return Icons.beach_access;
    }
  }

  Color get leaveTypeColor {
    switch (request.leaveType.toLowerCase()) {
      case 'annual':
        return Colors.blue;
      case 'sick':
        return Colors.red;
      case 'casual':
        return Colors.green;
      case 'maternity':
        return Colors.pink;
      case 'paternity':
        return Colors.blue;
      case 'unpaid':
        return Colors.grey;
      default:
        return Colors.blue;
    }
  }

  Widget get statusChip {
    Color color = request.status == 'approved' ? Colors.green :
                  request.status == 'rejected' ? Colors.red :
                  request.status == 'pending' ? Colors.orange : 
                  request.status == 'cancelled' ? Colors.grey : Colors.blue;
    
    IconData icon = request.status == 'approved' ? Icons.check_circle :
                   request.status == 'rejected' ? Icons.cancel :
                   request.status == 'pending' ? Icons.pending :
                   request.status == 'cancelled' ? Icons.block : Icons.help;
    
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          SizedBox(width: 4),
          Text(
            request.status.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget get attachmentIndicator {
    if (!request.hasAttachment) {
      return const SizedBox.shrink();
    }
    
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.blue.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.attach_file, size: 14, color: Colors.blue),
          SizedBox(width: 4),
          Text(
            'Attachment',
            style: TextStyle(
              fontSize: 12,
              color: Colors.blue,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget get approvalStatus {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildApprovalItem('Supervisor', request.supervisorApproval ?? 'pending'),
          Container(width: 1, height: 20, color: Colors.grey[300]),
          _buildApprovalItem('HOD', request.hodApproval ?? 'pending'),
        ],
      ),
    );
  }

  Widget _buildApprovalItem(String role, String status) {
    Color color = status == 'approved' ? Colors.green :
                  status == 'rejected' ? Colors.red : Colors.orange;
    
    return Column(
      children: [
        Text(
          role,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 2),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            status.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  // Method to update the request if needed (for real-time updates)
  void updateRequest(LeaveRequest newRequest) {
    // This would be called if the request gets updated from elsewhere
    // and we want to refresh this specific card
    notifyListeners();
  }
}