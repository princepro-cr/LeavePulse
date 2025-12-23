import 'package:flutter/material.dart';
import 'package:leavepulse/utils/app_colors.dart';
import 'package:leavepulse/widgets/pdf_report_generator.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_file/open_file.dart';
import 'dart:io';
import '../models/employee.dart';
import '../models/leave_request.dart';
import '../widgets/simple_bar_chart.dart';
 
class ReportsScreen extends StatelessWidget {
  final Employee employee;
  final List<LeaveRequest> leaveRequests;
  
  const ReportsScreen({super.key, required this.employee, required this.leaveRequests});

  // For Supervisor: Counts by type for their department
  Map<String, int> _countsByTypeForSupervisor() {
    final Map<String, int> counts = {};
    final departmentLeaves = leaveRequests.where((r) => r.department == employee.department);
    
    for (var r in departmentLeaves) {
      counts[r.leaveType] = (counts[r.leaveType] ?? 0) + 1;
    }
    return counts;
  }

  // For Employee: Counts by type for their own requests
  Map<String, int> _countsByTypeForEmployee() {
    final Map<String, int> counts = {};
    final myLeaves = leaveRequests.where((r) => r.employeeId == employee.id);
    
    for (var r in myLeaves) {
      counts[r.leaveType] = (counts[r.leaveType] ?? 0) + 1;
    }
    return counts;
  }

  // For Supervisor: Monthly counts for their department
  Map<int, int> _countsByMonthForSupervisor() {
    final Map<int, int> counts = {};
    final departmentLeaves = leaveRequests.where((r) => r.department == employee.department);
    
    for (var r in departmentLeaves) {
      final m = r.appliedDate.month;
      counts[m] = (counts[m] ?? 0) + 1;
    }
    return counts;
  }

  // For Employee: Monthly counts for their own requests
  Map<int, int> _countsByMonthForEmployee() {
    final Map<int, int> counts = {};
    final myLeaves = leaveRequests.where((r) => r.employeeId == employee.id);
    
    for (var r in myLeaves) {
      final m = r.appliedDate.month;
      counts[m] = (counts[m] ?? 0) + 1;
    }
    return counts;
  }

  // Get relevant leaves based on role
  List<LeaveRequest> _getRelevantLeaves() {
    if (employee.role == 'supervisor') {
      return leaveRequests.where((r) => r.department == employee.department).toList();
    } else {
      return leaveRequests.where((r) => r.employeeId == employee.id).toList();
    }
  }

  // Generate PDF Report using the new generator
  Future<void> _generateAndSavePDF(BuildContext context, DateTimeRange? dateRange) async {
    try {
      final relevantLeaves = _getRelevantLeaves();
      final filteredLeaves = dateRange != null 
          ? relevantLeaves.where((r) => 
              r.appliedDate.isAfter(dateRange.start.subtract(Duration(days: 1))) &&
              r.appliedDate.isBefore(dateRange.end.add(Duration(days: 1)))
            ).toList()
          : relevantLeaves;

      // Generate PDF using the new generator
      final PdfDocument document = await PdfReportGenerator.generateReport(
        employee: employee,
        leaves: filteredLeaves,
        dateRange: dateRange,
      );

      // Save the document
      final List<int> bytes = await document.save();
      document.dispose();
      
      // Get external storage directory
      final directory = await getApplicationDocumentsDirectory();
      final String path = directory.path;
      final String fileName = 'Leave_Summary_${DateTime.now().millisecondsSinceEpoch}.pdf';
      final File file = File('$path/$fileName');
      
      await file.writeAsBytes(bytes, flush: true);
      
      // Open the file
      await OpenFile.open('$path/$fileName');
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF report saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to generate PDF: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Show date range picker for report generation
  Future<void> _showReportDialog(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      currentDate: DateTime.now(),
      saveText: 'Generate Report',
      helpText: 'Select Date Range for Report',
    );
    
    if (picked != null) {
      await _generateAndSavePDF(context, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final relevantLeaves = _getRelevantLeaves();
    final isSupervisor = employee.role == 'supervisor';
    
    final typeCounts = isSupervisor ? _countsByTypeForSupervisor() : _countsByTypeForEmployee();
    final monthCounts = isSupervisor ? _countsByMonthForSupervisor() : _countsByMonthForEmployee();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;
        final isTablet = constraints.maxWidth >= 600 && constraints.maxWidth < 1200;
        final isDesktop = constraints.maxWidth >= 1200;
        
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: Text(
              'Leave Reports',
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
            actions: [
              Padding(
                padding: EdgeInsets.only(right: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: Icon(Icons.print, color: Colors.white),
                    onPressed: () => _showReportDialog(context),
                    tooltip: 'Generate PDF Report',
                  ),
                ),
              ),
            ],
          ),
          body: Padding(
            padding: EdgeInsets.all(isMobile ? 16 : 20),
            child: CustomScrollView(
              slivers: [
                // Header
                SliverToBoxAdapter(
                  child: _buildHeaderCard(isSupervisor, isMobile),
                ),
                
                SliverToBoxAdapter(
                  child: SizedBox(height: isMobile ? 20 : 24),
                ),

                // Print Button
                SliverToBoxAdapter(
                  child: _buildPrintButton(context, isMobile),
                ),
                
                SliverToBoxAdapter(
                  child: SizedBox(height: isMobile ? 20 : 24),
                ),

                // Overview Statistics
                SliverToBoxAdapter(
                  child: _buildOverviewSection(relevantLeaves, isSupervisor, isMobile, isTablet),
                ),
                
                SliverToBoxAdapter(
                  child: SizedBox(height: isMobile ? 20 : 24),
                ),

                // Charts Section
                if (isDesktop)
                  SliverToBoxAdapter(
                    child: _buildDesktopChartsSection(typeCounts, monthCounts, isSupervisor, isMobile),
                  )
                else if (isTablet)
                  SliverToBoxAdapter(
                    child: _buildTabletChartsSection(typeCounts, monthCounts, isSupervisor, isMobile),
                  )
                else
                  SliverList(
                    delegate: SliverChildListDelegate([
                      _buildLeaveTypeCard(typeCounts, isSupervisor, isMobile),
                      SizedBox(height: 16),
                      _buildMonthlyTrendsCard(monthCounts, isSupervisor, isMobile),
                    ]),
                  ),
                
                SliverToBoxAdapter(
                  child: SizedBox(height: isMobile ? 20 : 24),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPrintButton(BuildContext context, bool isMobile) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.success, AppColors.success.withOpacity(0.8)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Row(
          children: [
            Container(
              width: isMobile ? 50 : 60,
              height: isMobile ? 50 : 60,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
              ),
              child: Icon(Icons.picture_as_pdf, color: Colors.white, size: isMobile ? 24 : 28),
            ),
            SizedBox(width: isMobile ? 16 : 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Generate PDF Report',
                    style: TextStyle(
                      fontSize: isMobile ? 18 : 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Download a comprehensive summary of leave data with custom date ranges',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: isMobile ? 13 : 14,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: isMobile ? 12 : 16),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _showReportDialog(context),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 16 : 20,
                      vertical: isMobile ? 12 : 14,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.download, color: AppColors.success, size: isMobile ? 18 : 20),
                        SizedBox(width: 8),
                        Text(
                          'Generate',
                          style: TextStyle(
                            fontSize: isMobile ? 14 : 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard(bool isSupervisor, bool isMobile) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: EdgeInsets.all(isMobile ? 20 : 24),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.3),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: isMobile ? 50 : 60,
              height: isMobile ? 50 : 60,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
              ),
              child: Icon(Icons.analytics, color: Colors.white, size: isMobile ? 24 : 28),
            ),
            SizedBox(width: isMobile ? 16 : 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSupervisor ? 'Department Analytics' : 'My Leave Analytics',
                    style: TextStyle(
                      fontSize: isMobile ? 20 : 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    isSupervisor 
                      ? '${employee.department} Department Insights & Trends'
                      : 'Personal leave statistics and patterns analysis',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: isMobile ? 13 : 14,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewSection(List<LeaveRequest> leaves, bool isSupervisor, bool isMobile, bool isTablet) {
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
        padding: EdgeInsets.all(isMobile ? 20 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.assessment, color: AppColors.primary, size: isMobile ? 20 : 24),
                ),
                SizedBox(width: 12),
                Text(
                  'Overview Statistics',
                  style: TextStyle(
                    fontSize: isMobile ? 18 : 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 16 : 20),
            
            if (isSupervisor) 
              _buildSupervisorOverview(leaves, isMobile, isTablet)
            else 
              _buildEmployeeOverview(leaves, isMobile, isTablet),
          ],
        ),
      ),
    );
  }

  Widget _buildDesktopChartsSection(Map<String, int> typeCounts, Map<int, int> monthCounts, bool isSupervisor, bool isMobile) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 1,
          child: _buildLeaveTypeCard(typeCounts, isSupervisor, isMobile),
        ),
        SizedBox(width: 20),
        Expanded(
          flex: 1,
          child: _buildMonthlyTrendsCard(monthCounts, isSupervisor, isMobile),
        ),
      ],
    );
  }

  Widget _buildTabletChartsSection(Map<String, int> typeCounts, Map<int, int> monthCounts, bool isSupervisor, bool isMobile) {
    return Column(
      children: [
        _buildLeaveTypeCard(typeCounts, isSupervisor, isMobile),
        SizedBox(height: 20),
        _buildMonthlyTrendsCard(monthCounts, isSupervisor, isMobile),
      ],
    );
  }

  Widget _buildLeaveTypeCard(Map<String, int> typeCounts, bool isSupervisor, bool isMobile) {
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
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.leaveAnnual.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.pie_chart, color: AppColors.leaveAnnual, size: isMobile ? 18 : 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Leave Type Distribution',
                    style: TextStyle(
                      fontSize: isMobile ? 16 : 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 8 : 12),
            Text(
              isSupervisor 
                ? 'Distribution of leave types across ${employee.department} department'
                : 'Breakdown of your leave requests by type',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: isMobile ? 12 : 13,
                height: 1.4,
              ),
            ),
            SizedBox(height: isMobile ? 12 : 16),
            
            // Chart Container
            Container(
              height: isMobile ? 180 : 220,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: typeCounts.isEmpty 
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bar_chart, size: 40, color: AppColors.neutral),
                          SizedBox(height: 8),
                          Text(
                            'No Data Available',
                            style: TextStyle(
                              color: AppColors.neutral,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : SimpleBarChart(
                      data: typeCounts,
                      isInteractive: true,
                    ),
              ),
            ),
            SizedBox(height: isMobile ? 12 : 16),
            
            // Legend - Made more compact
            Wrap(
              spacing: isMobile ? 6 : 8,
              runSpacing: isMobile ? 6 : 8,
              children: typeCounts.entries.map((e) => 
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? 10 : 12, 
                    vertical: isMobile ? 6 : 8
                  ),
                  decoration: BoxDecoration(
                    color: _getLeaveTypeColor(e.key).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _getLeaveTypeColor(e.key).withOpacity(0.2)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: _getLeaveTypeColor(e.key),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        e.key,
                        style: TextStyle(
                          fontSize: isMobile ? 11 : 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(width: 4),
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: _getLeaveTypeColor(e.key).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          e.value.toString(),
                          style: TextStyle(
                            fontSize: isMobile ? 10 : 11,
                            fontWeight: FontWeight.w800,
                            color: _getLeaveTypeColor(e.key),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              ).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthlyTrendsCard(Map<int, int> monthCounts, bool isSupervisor, bool isMobile) {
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
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.trending_up, color: AppColors.success, size: isMobile ? 18 : 20),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Monthly Trends',
                    style: TextStyle(
                      fontSize: isMobile ? 16 : 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: isMobile ? 8 : 12),
            Text(
              isSupervisor
                ? 'Leave application patterns throughout the year'
                : 'Your leave applications by month',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: isMobile ? 12 : 13,
                height: 1.4,
              ),
            ),
            SizedBox(height: isMobile ? 12 : 16),
            
            // Chart Container
            Container(
              height: isMobile ? 180 : 220,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(12),
                child: monthCounts.isEmpty 
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.timeline, size: 40, color: AppColors.neutral),
                          SizedBox(height: 8),
                          Text(
                            'No Data Available',
                            style: TextStyle(
                              color: AppColors.neutral,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    )
                  : SimpleBarChart(
                      data: monthCounts.map((k, v) => MapEntry(_getMonthName(k), v)),
                      isInteractive: true,
                    ),
              ),
            ),
            SizedBox(height: isMobile ? 12 : 16),
            
            // Info Box
            Container(
              padding: EdgeInsets.all(isMobile ? 12 : 14),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primary.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info, color: AppColors.primary, size: isMobile ? 16 : 18),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Months shown: 1 = January, 12 = December\nHover over bars to see exact values',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: isMobile ? 11 : 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSupervisorOverview(List<LeaveRequest> leaves, bool isMobile, bool isTablet) {
    final total = leaves.length;
    final approved = leaves.where((r) => r.status.toLowerCase() == 'approved').length;
    final pending = leaves.where((r) => r.status.toLowerCase() == 'pending').length;
    final rejected = leaves.where((r) => r.status.toLowerCase() == 'rejected').length;

    final crossAxisCount = isMobile ? 2 : (isTablet ? 3 : 4);
    final childAspectRatio = isMobile ? 1.2 : (isTablet ? 1.3 : 1.4);

    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: isMobile ? 10 : 12,
      mainAxisSpacing: isMobile ? 10 : 12,
      childAspectRatio: childAspectRatio,
      children: [
        _buildStatCard('Total Requests', total, Icons.list_alt, AppColors.primary, isMobile),
        _buildStatCard('Approved', approved, Icons.check_circle, AppColors.success, isMobile),
        _buildStatCard('Pending', pending, Icons.pending_actions, AppColors.warning, isMobile),
        _buildStatCard('Rejected', rejected, Icons.cancel, AppColors.error, isMobile),
      ],
    );
  }

  Widget _buildEmployeeOverview(List<LeaveRequest> leaves, bool isMobile, bool isTablet) {
    final total = leaves.length;
    final approved = leaves.where((r) => r.status.toLowerCase() == 'approved').length;
    final pending = leaves.where((r) => r.status.toLowerCase() == 'pending').length;
    final rejected = leaves.where((r) => r.status.toLowerCase() == 'rejected').length;
    final cancelled = leaves.where((r) => r.status.toLowerCase() == 'cancelled').length;

    final crossAxisCount = isMobile ? 2 : (isTablet ? 3 : 4);
    final childAspectRatio = isMobile ? 1.2 : (isTablet ? 1.3 : 1.4);

    List<Widget> statCards = [
      _buildStatCard('Total Requests', total, Icons.list_alt, AppColors.primary, isMobile),
      _buildStatCard('Approved', approved, Icons.check_circle, AppColors.success, isMobile),
      _buildStatCard('Pending', pending, Icons.pending_actions, AppColors.warning, isMobile),
      _buildStatCard('Rejected', rejected, Icons.cancel, AppColors.error, isMobile),
    ];

    if (cancelled > 0) {
      statCards.add(_buildStatCard('Cancelled', cancelled, Icons.cancel_outlined, AppColors.neutral, isMobile));
    }

    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: isMobile ? 10 : 12,
      mainAxisSpacing: isMobile ? 10 : 12,
      childAspectRatio: childAspectRatio,
      children: statCards,
    );
  }

  Widget _buildStatCard(String title, int count, IconData icon, Color color, bool isMobile) {
    return Container(
      constraints: BoxConstraints(
        minHeight: 80,
        maxHeight: 120,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isMobile ? 5 : 6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: isMobile ? 16 : 18),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: isMobile ? 11 : 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            
            // Count with proper spacing
            SizedBox(height: isMobile ? 6 : 8),
            
            // Count number
            Text(
              '$count',
              style: TextStyle(
                fontSize: isMobile ? 20 : 22,
                fontWeight: FontWeight.w800,
                color: color,
                letterSpacing: 0.5,
                height: 1.0,
              ),
            ),
            
            // Gradient line with proper spacing
            SizedBox(height: isMobile ? 4 : 6),
            
            // Gradient underline
            Container(
              height: 3,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withOpacity(0.3)],
                ),
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getLeaveTypeColor(String leaveType) {
    switch (leaveType.toLowerCase()) {
      case 'annual': return AppColors.leaveAnnual;
      case 'sick': return AppColors.leaveSick;
      case 'casual': return AppColors.leaveCasual;
      case 'maternity': return AppColors.leaveMaternity;
      case 'paternity': return AppColors.leavePaternity;
      case 'unpaid': return AppColors.leaveUnpaid;
      default: return AppColors.primary;
    }
  }

  String _getMonthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }
}