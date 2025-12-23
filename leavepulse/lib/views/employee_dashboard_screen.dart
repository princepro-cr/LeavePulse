import 'package:flutter/material.dart';
import 'package:leavepulse/provider/notification_provider.dart';
import 'package:leavepulse/screens/notifications_screen.dart';
import 'package:leavepulse/screens/reports_screen.dart' hide AppColors;
import 'package:leavepulse/utils/app_colors.dart';
import 'package:leavepulse/views/leave_history_screen.dart';
import 'package:leavepulse/views/apply_leave_screen.dart';
import 'package:leavepulse/views/profile_screen.dart';
import 'package:provider/provider.dart';
import 'package:leavepulse/routes/app_router.dart';
import '../viewmodels/employee_dashboard_viewmodel.dart';
import '../models/employee.dart';
import '../models/leave_request.dart';
import '../services/leave_service.dart';

class EmployeeDashboard extends StatefulWidget {
  final Employee employee;
  const EmployeeDashboard({super.key, required this.employee});

  @override
  _EmployeeDashboardState createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard> {
  int _selectedIndex = 0;
  String _currentFilter = 'All';
  bool _showCalendarView = true;
  DateTime _currentMonth = DateTime.now();
  final PageController _pageController = PageController();
  DateTime? _currentBackPressTime;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _pageController.jumpToPage(index);
  }

  void _navigateToMonth(int direction) {
    setState(() {
      _currentMonth = DateTime(
        _currentMonth.year,
        _currentMonth.month + direction,
        1,
      );
    });
  }

  Future<bool> _onWillPop() async {
    final now = DateTime.now();
    if (_currentBackPressTime == null ||
        now.difference(_currentBackPressTime!) > const Duration(seconds: 2)) {
      _currentBackPressTime = now;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Press back again to exit app'),
          duration: const Duration(seconds: 2),
          backgroundColor: AppColors.primary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
      return false;
    }
    return true;
  }

 void _navigateToNotifications() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => NotificationsScreen(employee: widget.employee),
    ),
  );
}

  void _navigateToProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfileScreen(employee: widget.employee),
      ),
    );
  }

  void _showExitConfirmationDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.exit_to_app,
                        color: AppColors.warning,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Exit App',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Are you sure you want to exit the application?',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info,
                        color: AppColors.warning,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You will be logged out and need to sign in again to access your dashboard',
                          style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(color: AppColors.border),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pop(context); // Close dialog
                          AppRoutes.pushNamedAndRemoveUntil(
                            context,
                            AppRoutes.login,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.warning,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                          shadowColor: AppColors.warning.withOpacity(0.3),
                        ),
                        child: const Text(
                          'Exit App',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
void initState() {
  super.initState();
  // Initialize notification provider when dashboard loads
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Provider.of<NotificationProvider>(context, listen: false)
        .initialize(widget.employee.id);
  });
}

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: ChangeNotifierProvider(
        create: (context) => EmployeeDashboardViewModel(widget.employee),
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: _selectedIndex == 0 ? _buildAppBar(isSmallScreen) : null,
          body: Consumer<EmployeeDashboardViewModel>(
            builder: (context, viewModel, child) {
              if (viewModel.isLoading) {
                return _buildLoadingState(isSmallScreen);
              }

              if (viewModel.error.isNotEmpty) {
                return _buildErrorState(viewModel, isSmallScreen);
              }

              final myRequests = viewModel.leaveRequests
                  .where((r) => r.employeeId == widget.employee.id)
                  .toList();

              return PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildDashboard(viewModel, isSmallScreen),
                  _buildApplyLeaveScreen(viewModel),
                  _buildLeaveHistoryScreen(myRequests),
                  _buildReportsScreen(myRequests),
                  _buildDashboard(viewModel, isSmallScreen),
                ],
              );
            },
          ),
          bottomNavigationBar: _buildBottomNavigationBar(isSmallScreen),
        ),
      ),
    );
  }

  Widget _buildApplyLeaveScreen(EmployeeDashboardViewModel viewModel) {
    return ApplyLeaveScreen(
      employee: widget.employee,
      leaveBalances: viewModel.leaveBalances,
    );
  }

  Widget _buildLeaveHistoryScreen(List<LeaveRequest> myRequests) {
    return LeaveHistoryScreen(
      employee: widget.employee,
      leaveRequests: myRequests,
    );
  }

  Widget _buildReportsScreen(List<LeaveRequest> myRequests) {
    return ReportsScreen(employee: widget.employee, leaveRequests: myRequests);
  }

  Widget _buildLoadingState(bool isSmallScreen) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: isSmallScreen ? 60 : 70,
            height: isSmallScreen ? 60 : 70,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: const AlwaysStoppedAnimation(AppColors.primary),
            ),
          ),
          SizedBox(height: isSmallScreen ? 20 : 24),
          Text(
            'Loading Dashboard',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: isSmallScreen ? 16 : 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: isSmallScreen ? 6 : 8),
          Text(
            'Please wait while we load your data',
            style: TextStyle(
              color: AppColors.neutral,
              fontSize: isSmallScreen ? 13 : 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: isSmallScreen ? 70 : 90,
              height: isSmallScreen ? 70 : 90,
              decoration: BoxDecoration(
                color: AppColors.error.withOpacity(0.1),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.error_outline,
                color: AppColors.error,
                size: isSmallScreen ? 36 : 44,
              ),
            ),
            SizedBox(height: isSmallScreen ? 20 : 24),
            Text(
              'Something went wrong',
              style: TextStyle(
                fontSize: isSmallScreen ? 18 : 22,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: isSmallScreen ? 8 : 12),
            Text(
              viewModel.error,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.neutral,
                fontSize: isSmallScreen ? 14 : 15,
                height: 1.4,
              ),
            ),
            SizedBox(height: isSmallScreen ? 20 : 28),
            ElevatedButton(
              onPressed: viewModel.isLoading
                  ? null
                  : () async {
                      await viewModel.loadLeaveRequests();
                      await viewModel.loadLeaveBalances();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 30 : 36,
                  vertical: isSmallScreen ? 14 : 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 3,
                shadowColor: AppColors.primary.withOpacity(0.3),
              ),
              child: Text(
                'Try Again',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: isSmallScreen ? 14 : 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isSmallScreen) {
    return AppBar(
      automaticallyImplyLeading: false,
      title: Row(
        children: [
          Container(
            width: isSmallScreen ? 40 : 44,
            height: isSmallScreen ? 40 : 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.work_outline,
              color: Colors.white,
              size: isSmallScreen ? 18 : 20,
            ),
          ),
          SizedBox(width: isSmallScreen ? 12 : 16),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Employee Dashboard',
                  style: TextStyle(
                    fontSize: isSmallScreen ? 16 : 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.employee.firstName} ${widget.employee.lastName}',
                  style: TextStyle(
                    fontSize: isSmallScreen ? 12 : 13,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w400,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      backgroundColor: AppColors.primary,
      elevation: 0,
      shadowColor: Colors.black.withOpacity(0.3),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      actions: [
         
// Notification button with badge
Consumer<NotificationProvider>(
  builder: (context, provider, child) {
    return Stack(
      children: [
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.15),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.notifications_outlined,
              color: Colors.white,
              size: 20,
            ),
          ),
          onPressed: _navigateToNotifications,
          tooltip: 'Notifications',
        ),
        // Red counter badge - Positioned on the top-right of the icon
        if (provider.unreadCount > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                provider.unreadCount > 9 ? '9+' : provider.unreadCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  },
),
        // Profile button
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.15),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.person_outline,
              color: Colors.white,
              size: 20,
            ),
          ),
          onPressed: _navigateToProfile,
          tooltip: 'Profile',
        ),
        // Refresh button
        Consumer<EmployeeDashboardViewModel>(
          builder: (context, viewModel, child) {
            return Container(
              margin: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.15),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.refresh,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                onPressed: viewModel.isLoading
                    ? null
                    : () async {
                        await viewModel.loadLeaveRequests();
                        await viewModel.loadLeaveBalances();
                      },
                tooltip: 'Refresh Data',
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBottomNavigationBar(bool isSmallScreen) {
    return Container(
      margin: EdgeInsets.all(isSmallScreen ? 8 : 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BottomNavigationBar(
          items: <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _selectedIndex == 0
                      ? AppColors.primary.withOpacity(0.15)
                      : Colors.transparent,
                ),
                child: Icon(
                  _selectedIndex == 0
                      ? Icons.dashboard
                      : Icons.dashboard_outlined,
                  size: isSmallScreen ? 20 : 22,
                  color: _selectedIndex == 0
                      ? AppColors.primary
                      : AppColors.neutral,
                ),
              ),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _selectedIndex == 1
                      ? AppColors.success.withOpacity(0.15)
                      : Colors.transparent,
                ),
                child: Icon(
                  _selectedIndex == 1
                      ? Icons.add_circle
                      : Icons.add_circle_outlined,
                  size: isSmallScreen ? 20 : 22,
                  color: _selectedIndex == 1
                      ? AppColors.success
                      : AppColors.neutral,
                ),
              ),
              label: 'Apply',
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _selectedIndex == 2
                      ? AppColors.secondary.withOpacity(0.15)
                      : Colors.transparent,
                ),
                child: Icon(
                  _selectedIndex == 2 ? Icons.history : Icons.history_outlined,
                  size: isSmallScreen ? 20 : 22,
                  color: _selectedIndex == 2
                      ? AppColors.secondary
                      : AppColors.neutral,
                ),
              ),
              label: 'History',
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _selectedIndex == 3
                      ? AppColors.warning.withOpacity(0.15)
                      : Colors.transparent,
                ),
                child: Icon(
                  _selectedIndex == 3
                      ? Icons.analytics
                      : Icons.analytics_outlined,
                  size: isSmallScreen ? 20 : 22,
                  color: _selectedIndex == 3
                      ? AppColors.warning
                      : AppColors.neutral,
                ),
              ),
              label: 'Reports',
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _selectedIndex == 4
                      ? AppColors.neutral.withOpacity(0.15)
                      : Colors.transparent,
                ),
                child: Icon(
                  _selectedIndex == 4 ? Icons.logout : Icons.logout_outlined,
                  size: isSmallScreen ? 20 : 22,
                  color: _selectedIndex == 4
                      ? AppColors.neutral
                      : AppColors.neutral,
                ),
              ),
              label: 'Logout',
            ),
          ],
          currentIndex: _selectedIndex,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.neutral,
          selectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: isSmallScreen ? 10 : 11,
            color: AppColors.primary,
          ),
          unselectedLabelStyle: TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: isSmallScreen ? 10 : 11,
            color: AppColors.neutral,
          ),
          onTap: (index) {
            if (index == 4) {
              _showExitConfirmationDialog(); // Show exit confirmation for logout
            } else {
              _onItemTapped(index);
            }
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          showUnselectedLabels: true,
          elevation: 8,
        ),
      ),
    );
  }

  Widget _buildDashboard(
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    final myRequests = viewModel.leaveRequests
        .where((r) => r.employeeId == widget.employee.id)
        .toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isSmallScreen ? 16 : 24,
          vertical: isSmallScreen ? 16 : 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildWelcomeCard(isSmallScreen),
            SizedBox(height: isSmallScreen ? 24 : 32),
            _buildLeaveBalancesSection(viewModel, isSmallScreen),
            SizedBox(height: isSmallScreen ? 24 : 32),
            _buildLeaveRequestsSection(myRequests, viewModel, isSmallScreen),
            SizedBox(height: isSmallScreen ? 20 : 24),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeCard(bool isSmallScreen) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(isSmallScreen ? 20 : 28),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome Back! 👋',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 20 : 24,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 8 : 12),
                  Text(
                    '${widget.employee.firstName} ${widget.employee.lastName}',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 15 : 18,
                      color: Colors.white.withOpacity(0.95),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: isSmallScreen ? 6 : 10),
                  Text(
                    'Ready to manage your leave requests efficiently and effectively',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 12 : 14,
                      color: Colors.white.withOpacity(0.85),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: isSmallScreen ? 16 : 20),
            Container(
              width: isSmallScreen ? 60 : 80,
              height: isSmallScreen ? 60 : 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.18),
                border: Border.all(
                  color: Colors.white.withOpacity(0.4),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.work_outline,
                color: Colors.white,
                size: isSmallScreen ? 28 : 36,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLeaveBalancesSection(
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    final leaveTypes = [
      _LeaveTypeData('Annual', Icons.beach_access, AppColors.leaveAnnual, 21),
      _LeaveTypeData('Sick', Icons.medical_services, AppColors.leaveSick, 14),
      _LeaveTypeData('Casual', Icons.coffee, AppColors.leaveCasual, 7),
      _LeaveTypeData(
        'Maternity',
        Icons.family_restroom,
        AppColors.leaveMaternity,
        84,
      ),
      _LeaveTypeData(
        'Paternity',
        Icons.child_care,
        AppColors.leavePaternity,
        7,
      ),
      _LeaveTypeData('Unpaid', Icons.money_off, AppColors.leaveUnpaid, 0),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.account_balance_wallet,
                color: AppColors.primary,
                size: isSmallScreen ? 20 : 22,
              ),
            ),
            SizedBox(width: isSmallScreen ? 8 : 12),
            Text(
              'Leave Balances',
              style: TextStyle(
                fontSize: isSmallScreen ? 18 : 22,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        SizedBox(height: isSmallScreen ? 16 : 20),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isSmallScreen ? 3 : 6,
            crossAxisSpacing: isSmallScreen ? 8 : 12,
            mainAxisSpacing: isSmallScreen ? 8 : 12,
            childAspectRatio: isSmallScreen ? 0.75 : 0.85,
          ),
          itemCount: leaveTypes.length,
          itemBuilder: (context, index) {
            final leaveType = leaveTypes[index];
            final balance = viewModel.leaveBalances[leaveType.name] ?? 0;
            final maxDays = leaveType.maxDays;
            final percentage = maxDays > 0 ? balance / maxDays : 0.0;

            return _buildCircularBalanceCard(
              leaveType.name,
              balance,
              leaveType.icon,
              leaveType.color,
              percentage,
              isSmallScreen,
            );
          },
        ),
      ],
    );
  }

  Widget _buildCircularBalanceCard(
    String title,
    int balance,
    IconData icon,
    Color color,
    double percentage,
    bool isSmallScreen,
  ) {
    return Container(
      height: isSmallScreen ? 90 : 110,
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: Container(
          padding: EdgeInsets.all(isSmallScreen ? 6 : 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, AppColors.background],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: isSmallScreen ? 36 : 48,
                    height: isSmallScreen ? 36 : 48,
                    child: CircularProgressIndicator(
                      value: percentage,
                      backgroundColor: color.withOpacity(0.15),
                      valueColor: AlwaysStoppedAnimation(color),
                      strokeWidth: 4,
                    ),
                  ),
                  Container(
                    width: isSmallScreen ? 22 : 30,
                    height: isSmallScreen ? 22 : 30,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      color: color,
                      size: isSmallScreen ? 12 : 16,
                    ),
                  ),
                ],
              ),
              SizedBox(height: isSmallScreen ? 4 : 8),
              Text(
                balance.toString(),
                style: TextStyle(
                  fontSize: isSmallScreen ? 13 : 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              SizedBox(height: 2),
              Flexible(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 8 : 10,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeaveRequestsSection(
    List<LeaveRequest> requests,
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.calendar_month,
                    color: AppColors.warning,
                    size: isSmallScreen ? 20 : 22,
                  ),
                ),
                SizedBox(width: isSmallScreen ? 8 : 12),
                Expanded(
                  child: Text(
                    'My Leave Requests',
                    style: TextStyle(
                      fontSize: isSmallScreen ? 16 : 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            SizedBox(height: isSmallScreen ? 12 : 16),
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildViewToggleButton(
                      'Calendar',
                      Icons.calendar_today,
                      true,
                      isSmallScreen,
                    ),
                    _buildViewToggleButton(
                      'List',
                      Icons.list_alt,
                      false,
                      isSmallScreen,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: isSmallScreen ? 16 : 20),

        _buildFilterChips(viewModel, isSmallScreen),
        SizedBox(height: isSmallScreen ? 16 : 20),

        if (requests.isEmpty)
          _buildEmptyRequestsState(_currentFilter, isSmallScreen)
        else if (_showCalendarView)
          _buildCalendarView(requests, viewModel, isSmallScreen)
        else
          _buildProfessionalListView(requests, viewModel, isSmallScreen),
      ],
    );
  }

  Widget _buildViewToggleButton(
    String text,
    IconData icon,
    bool isCalendar,
    bool isSmallScreen,
  ) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showCalendarView = isCalendar;
        });
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isSmallScreen ? 12 : 16,
          vertical: isSmallScreen ? 6 : 10,
        ),
        decoration: BoxDecoration(
          color: _showCalendarView == isCalendar
              ? AppColors.primary
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: isSmallScreen ? 12 : 16,
              color: _showCalendarView == isCalendar
                  ? Colors.white
                  : AppColors.neutral,
            ),
            SizedBox(width: isSmallScreen ? 4 : 6),
            Text(
              text,
              style: TextStyle(
                fontSize: isSmallScreen ? 10 : 12,
                fontWeight: FontWeight.w600,
                color: _showCalendarView == isCalendar
                    ? Colors.white
                    : AppColors.neutral,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfessionalListView(
    List<LeaveRequest> requests,
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    final filteredRequests = _filterRequests(requests, _currentFilter);

    return Column(
      children: filteredRequests
          .map(
            (request) => Container(
              margin: EdgeInsets.only(bottom: isSmallScreen ? 12 : 16),
              child: _buildProfessionalRequestItem(
                request,
                viewModel,
                isSmallScreen,
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildProfessionalRequestItem(
    LeaveRequest request,
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    final statusColors = {
      'pending': AppColors.warning,
      'approved': AppColors.success,
      'rejected': AppColors.error,
      'cancelled': AppColors.neutral,
    };

    final leaveTypeColors = {
      'Annual': AppColors.leaveAnnual,
      'Sick': AppColors.leaveSick,
      'Casual': AppColors.leaveCasual,
      'Maternity': AppColors.leaveMaternity,
      'Paternity': AppColors.leavePaternity,
      'Unpaid': AppColors.leaveUnpaid,
    };

    final statusColor =
        statusColors[request.status.toLowerCase()] ?? AppColors.neutral;
    final leaveTypeColor =
        leaveTypeColors[request.leaveType] ?? AppColors.primary;

    return GestureDetector(
      onTap: () {
        _navigateToLeaveDetails(request);
      },
      child: Material(
        elevation: 2,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, AppColors.background],
            ),
          ),
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isSmallScreen ? 10 : 12,
                          vertical: isSmallScreen ? 6 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: leaveTypeColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: leaveTypeColor.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getLeaveTypeIcon(request.leaveType),
                              color: leaveTypeColor,
                              size: isSmallScreen ? 12 : 14,
                            ),
                            SizedBox(width: isSmallScreen ? 4 : 6),
                            Flexible(
                              child: Text(
                                request.leaveType,
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 11 : 12,
                                  fontWeight: FontWeight.w700,
                                  color: leaveTypeColor,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(width: isSmallScreen ? 6 : 8),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 10 : 12,
                        vertical: isSmallScreen ? 6 : 8,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: statusColor.withOpacity(0.3)),
                      ),
                      child: Text(
                        request.status.toUpperCase(),
                        style: TextStyle(
                          fontSize: isSmallScreen ? 9 : 10,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isSmallScreen ? 12 : 16),

                Wrap(
                  spacing: isSmallScreen ? 8 : 12,
                  runSpacing: isSmallScreen ? 6 : 8,
                  children: [
                    _buildInfoItem(
                      Icons.calendar_today,
                      '${_formatDate(request.startDate)} - ${_formatDate(request.endDate)}',
                      AppColors.textSecondary,
                      isSmallScreen,
                    ),
                    _buildInfoItem(
                      Icons.access_time,
                      '${request.totalDays} ${request.totalDays == 1 ? 'Day' : 'Days'}',
                      AppColors.primary,
                      isSmallScreen,
                    ),
                  ],
                ),
                SizedBox(height: isSmallScreen ? 10 : 12),

                if (request.reason.isNotEmpty)
                  Column(
                    children: [
                      Divider(color: AppColors.border),
                      SizedBox(height: isSmallScreen ? 10 : 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.note_outlined,
                            size: isSmallScreen ? 14 : 16,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(width: isSmallScreen ? 6 : 8),
                          Expanded(
                            child: Text(
                              request.reason,
                              style: TextStyle(
                                fontSize: isSmallScreen ? 13 : 14,
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                if (request.status.toLowerCase() == 'pending')
                  Column(
                    children: [
                      SizedBox(height: isSmallScreen ? 12 : 16),
                      Divider(color: AppColors.border),
                      SizedBox(height: isSmallScreen ? 10 : 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: OutlinedButton.icon(
                          icon: Icon(
                            Icons.cancel_outlined,
                            size: isSmallScreen ? 14 : 16,
                          ),
                          onPressed: () =>
                              _showCancelDialog(request, viewModel),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: BorderSide(color: AppColors.error),
                            padding: EdgeInsets.symmetric(
                              horizontal: isSmallScreen ? 12 : 16,
                              vertical: isSmallScreen ? 6 : 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          label: Text(
                            'Cancel Request',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: isSmallScreen ? 13 : 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(
    IconData icon,
    String text,
    Color color,
    bool isSmallScreen,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: isSmallScreen ? 14 : 16, color: color),
        SizedBox(width: isSmallScreen ? 4 : 6),
        Flexible(
          child: Text(
            text,
            style: TextStyle(
              fontSize: isSmallScreen ? 13 : 14,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  IconData _getLeaveTypeIcon(String leaveType) {
    switch (leaveType) {
      case 'Annual':
        return Icons.beach_access;
      case 'Sick':
        return Icons.medical_services;
      case 'Casual':
        return Icons.coffee;
      case 'Maternity':
        return Icons.family_restroom;
      case 'Paternity':
        return Icons.child_care;
      case 'Unpaid':
        return Icons.money_off;
      default:
        return Icons.work_outline;
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day} ${_getMonthAbbreviation(date.month)} ${date.year}';
  }

  Widget _buildCalendarView(
    List<LeaveRequest> requests,
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    final filteredRequests = _filterRequests(requests, _currentFilter);

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 12 : 20),
        child: Column(
          children: [
            _buildCalendarHeader(isSmallScreen),
            SizedBox(height: isSmallScreen ? 16 : 20),
            _buildCalendarGrid(filteredRequests, viewModel, isSmallScreen),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarHeader(bool isSmallScreen) {
    final monthYear =
        '${_getMonthName(_currentMonth.month)} ${_currentMonth.year}';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isSmallScreen ? 10 : 12,
              vertical: isSmallScreen ? 6 : 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              monthYear,
              style: TextStyle(
                fontSize: isSmallScreen ? 14 : 16,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        SizedBox(width: isSmallScreen ? 6 : 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: IconButton(
                icon: Icon(
                  Icons.chevron_left,
                  size: isSmallScreen ? 16 : 20,
                  color: AppColors.primary,
                ),
                onPressed: () => _navigateToMonth(-1),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: EdgeInsets.all(isSmallScreen ? 6 : 8),
                ),
              ),
            ),
            SizedBox(width: isSmallScreen ? 6 : 8),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: IconButton(
                icon: Icon(
                  Icons.chevron_right,
                  size: isSmallScreen ? 16 : 20,
                  color: AppColors.primary,
                ),
                onPressed: () => _navigateToMonth(1),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: EdgeInsets.all(isSmallScreen ? 6 : 8),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCalendarGrid(
    List<LeaveRequest> requests,
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    final firstDay = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final startDate = firstDay.subtract(Duration(days: firstDay.weekday));
    final now = DateTime.now();

    return Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: isSmallScreen ? 1.0 : 1.3,
          ),
          itemCount: 7,
          itemBuilder: (context, index) {
            final days = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
            return Container(
              alignment: Alignment.center,
              child: Text(
                days[index],
                style: TextStyle(
                  fontSize: isSmallScreen ? 9 : 11,
                  fontWeight: FontWeight.w700,
                  color: index == 0
                      ? AppColors.error
                      : index == 6
                      ? AppColors.primary
                      : AppColors.textPrimary,
                ),
              ),
            );
          },
        ),
        SizedBox(height: isSmallScreen ? 6 : 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: isSmallScreen ? 0.8 : 1.1,
          ),
          itemCount: 42,
          itemBuilder: (context, index) {
            final currentDate = startDate.add(Duration(days: index));
            final isCurrentMonth = currentDate.month == _currentMonth.month;
            final isToday =
                currentDate.day == now.day &&
                currentDate.month == now.month &&
                currentDate.year == now.year;

            final leavesOnDate = requests.where((leave) {
              return currentDate.isAfter(
                    leave.startDate.subtract(const Duration(days: 1)),
                  ) &&
                  currentDate.isBefore(
                    leave.endDate.add(const Duration(days: 1)),
                  );
            }).toList();

            return Container(
              margin: const EdgeInsets.all(1),
              decoration: BoxDecoration(
                color: isToday
                    ? AppColors.primary.withOpacity(0.1)
                    : isCurrentMonth
                    ? Colors.white
                    : AppColors.background,
                borderRadius: BorderRadius.circular(6),
                border: isToday
                    ? Border.all(color: AppColors.primary, width: 1.5)
                    : null,
                boxShadow: isCurrentMonth
                    ? [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 1,
                          offset: const Offset(0, 1),
                        ),
                      ]
                    : null,
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Text(
                      currentDate.day.toString(),
                      style: TextStyle(
                        fontSize: isSmallScreen ? 8 : 10,
                        fontWeight: isToday
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: isCurrentMonth
                            ? (isToday
                                  ? AppColors.primary
                                  : AppColors.textPrimary)
                            : AppColors.neutral,
                      ),
                    ),
                  ),

                  if (leavesOnDate.isNotEmpty)
                    Positioned(
                      bottom: 2,
                      left: 2,
                      right: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...leavesOnDate
                              .take(1)
                              .map(
                                (leave) => GestureDetector(
                                  onTap: () {
                                    _navigateToLeaveDetails(leave);
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 1),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                      vertical: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _getLeaveStatusColor(
                                        leave.status,
                                      ).withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(3),
                                      border: Border.all(
                                        color: _getLeaveStatusColor(
                                          leave.status,
                                        ).withOpacity(0.4),
                                        width: 0.5,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 3,
                                          height: 3,
                                          decoration: BoxDecoration(
                                            color: _getLeaveStatusColor(
                                              leave.status,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 1),
                                        Expanded(
                                          child: Text(
                                            leave.leaveType.substring(0, 2),
                                            style: TextStyle(
                                              fontSize: isSmallScreen ? 5 : 7,
                                              fontWeight: FontWeight.w700,
                                              color: _getLeaveStatusColor(
                                                leave.status,
                                              ),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          if (leavesOnDate.length > 1)
                            GestureDetector(
                              onTap: () {
                                _showAllLeavesForDate(
                                  currentDate,
                                  leavesOnDate,
                                  isSmallScreen,
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.border,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Text(
                                  '+${leavesOnDate.length - 1}',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 5 : 7,
                                    color: AppColors.neutral,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  void _navigateToLeaveDetails(LeaveRequest leave) {
    AppRoutes.pushNamed(
      context,
      AppRoutes.leaveDetails,
      arguments: {'request': leave, 'employee': widget.employee},
    );
  }

  void _showAllLeavesForDate(
    DateTime date,
    List<LeaveRequest> leaves,
    bool isSmallScreen,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: EdgeInsets.all(isSmallScreen ? 16 : 20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 20,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: isSmallScreen ? 16 : 20),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 20 : 24,
                ),
                child: Text(
                  'Leave Requests for ${_formatDisplayDate(date)}',
                  style: TextStyle(
                    fontSize: isSmallScreen ? 16 : 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              SizedBox(height: isSmallScreen ? 16 : 20),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 16 : 20,
                  ),
                  itemCount: leaves.length,
                  itemBuilder: (context, index) {
                    final leave = leaves[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        _navigateToLeaveDetails(leave);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                        decoration: BoxDecoration(
                          color: _getLeaveStatusColor(
                            leave.status,
                          ).withOpacity(0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _getLeaveStatusColor(
                              leave.status,
                            ).withOpacity(0.2),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: _getLeaveStatusColor(leave.status),
                                shape: BoxShape.circle,
                              ),
                            ),
                            SizedBox(width: isSmallScreen ? 12 : 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    leave.leaveType,
                                    style: TextStyle(
                                      fontSize: isSmallScreen ? 13 : 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: isSmallScreen ? 4 : 6),
                                  Text(
                                    '${_formatDateRange(leave.startDate, leave.endDate)} • ${leave.totalDays} days',
                                    style: TextStyle(
                                      fontSize: isSmallScreen ? 11 : 13,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: _getLeaveStatusColor(
                                  leave.status,
                                ).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: _getLeaveStatusColor(
                                    leave.status,
                                  ).withOpacity(0.3),
                                ),
                              ),
                              child: Text(
                                leave.status.toUpperCase(),
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 9 : 11,
                                  fontWeight: FontWeight.w800,
                                  color: _getLeaveStatusColor(leave.status),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: isSmallScreen ? 20 : 24),
            ],
          ),
        );
      },
    );
  }

  String _formatDisplayDate(DateTime date) {
    return '${date.day} ${_getMonthAbbreviation(date.month)} ${date.year}';
  }

  Color _getLeaveStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.success;
      case 'pending':
        return AppColors.warning;
      case 'rejected':
        return AppColors.error;
      default:
        return AppColors.neutral;
    }
  }

  String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }

  Widget _buildFilterChips(
    EmployeeDashboardViewModel viewModel,
    bool isSmallScreen,
  ) {
    final filters = [
      'All',
      'Pending',
      'Approved',
      'Rejected',
      'Cancelled',
      'This Month',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final int count = _getFilterCount(viewModel, filter);

          return Container(
            margin: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    filter,
                    style: TextStyle(
                      fontSize: isSmallScreen ? 11 : 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: _getFilterColor(filter).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      count.toString(),
                      style: TextStyle(
                        fontSize: isSmallScreen ? 9 : 11,
                        fontWeight: FontWeight.w800,
                        color: _getFilterColor(filter),
                      ),
                    ),
                  ),
                ],
              ),
              selected: _currentFilter == filter,
              onSelected: (selected) {
                setState(() {
                  _currentFilter = selected ? filter : 'All';
                });
              },
              backgroundColor: Colors.white,
              selectedColor: _getFilterColor(filter),
              labelStyle: TextStyle(
                color: _currentFilter == filter
                    ? Colors.white
                    : AppColors.textPrimary,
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
        }).toList(),
      ),
    );
  }

  int _getFilterCount(EmployeeDashboardViewModel viewModel, String filter) {
    final myRequests = viewModel.leaveRequests
        .where((r) => r.employeeId == widget.employee.id)
        .toList();

    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);

    switch (filter) {
      case 'All':
        return myRequests.length;
      case 'Pending':
        return myRequests
            .where((r) => r.status.toLowerCase() == 'pending')
            .length;
      case 'Approved':
        return myRequests
            .where((r) => r.status.toLowerCase() == 'approved')
            .length;
      case 'Rejected':
        return myRequests
            .where((r) => r.status.toLowerCase() == 'rejected')
            .length;
      case 'Cancelled':
        return myRequests
            .where((r) => r.status.toLowerCase() == 'cancelled')
            .length;
      case 'This Month':
        return myRequests
            .where(
              (r) =>
                  (r.startDate.isAfter(
                    firstDayOfMonth.subtract(const Duration(days: 1)),
                  ) &&
                  r.startDate.isBefore(
                    lastDayOfMonth.add(const Duration(days: 1)),
                  )),
            )
            .length;
      default:
        return 0;
    }
  }

  Color _getFilterColor(String filter) {
    switch (filter) {
      case 'Pending':
        return AppColors.warning;
      case 'Approved':
        return AppColors.success;
      case 'Rejected':
        return AppColors.error;
      case 'Cancelled':
        return AppColors.neutral;
      case 'This Month':
        return AppColors.primary;
      default:
        return AppColors.primary;
    }
  }

  Widget _buildEmptyRequestsState(String filter, bool isSmallScreen) {
    final messages = {
      'All': 'No leave requests yet',
      'Pending': 'No pending leave requests',
      'Approved': 'No approved leave requests',
      'Rejected': 'No rejected leave requests',
      'Cancelled': 'No cancelled leave requests',
      'This Month': 'No leave requests this month',
    };

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: EdgeInsets.all(isSmallScreen ? 24 : 40),
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: isSmallScreen ? 60 : 80,
              height: isSmallScreen ? 60 : 80,
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(
                Icons.calendar_today,
                size: isSmallScreen ? 28 : 36,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: isSmallScreen ? 16 : 20),
            Text(
              messages[filter] ?? 'No leave requests',
              style: TextStyle(
                fontSize: isSmallScreen ? 16 : 20,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: isSmallScreen ? 8 : 12),
            Text(
              filter == 'All'
                  ? 'Apply for your first leave request using the "Apply Leave" button below'
                  : 'Try changing the filter or apply for new leave',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: isSmallScreen ? 12 : 14,
                color: AppColors.neutral,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<LeaveRequest> _filterRequests(
    List<LeaveRequest> requests,
    String filter,
  ) {
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);

    switch (filter) {
      case 'Pending':
        return requests
            .where((r) => r.status.toLowerCase() == 'pending')
            .toList();
      case 'Approved':
        return requests
            .where((r) => r.status.toLowerCase() == 'approved')
            .toList();
      case 'Rejected':
        return requests
            .where((r) => r.status.toLowerCase() == 'rejected')
            .toList();
      case 'Cancelled':
        return requests
            .where((r) => r.status.toLowerCase() == 'cancelled')
            .toList();
      case 'This Month':
        return requests
            .where(
              (r) =>
                  (r.startDate.isAfter(
                    firstDayOfMonth.subtract(const Duration(days: 1)),
                  ) &&
                  r.startDate.isBefore(
                    lastDayOfMonth.add(const Duration(days: 1)),
                  )),
            )
            .toList();
      default:
        return requests;
    }
  }

  String _getMonthAbbreviation(int month) {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    return months[month - 1];
  }

  String _formatDateRange(DateTime start, DateTime end) {
    final startStr = '${start.day} ${_getMonthAbbreviation(start.month)}';
    final endStr = '${end.day} ${_getMonthAbbreviation(end.month)} ${end.year}';
    return '$startStr - $endStr';
  }

  void _showCancelDialog(
    LeaveRequest request,
    EmployeeDashboardViewModel viewModel,
  ) async {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.warning_amber,
                        color: AppColors.error,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Cancel Leave Request',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Are you sure you want to cancel this leave request?',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withOpacity(0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.info,
                        color: AppColors.warning,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${request.totalDays} days of ${request.leaveType} leave will be restored to your balance',
                          style: const TextStyle(
                            color: AppColors.warning,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(color: AppColors.border),
                        ),
                        child: const Text(
                          'Keep Request',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            await LeaveService.cancelLeaveRequestWithBalanceRestore(
                              request.id,
                            );
                            await viewModel.loadLeaveRequests();
                            await viewModel.loadLeaveBalances();

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text(
                                  'Leave request cancelled successfully!',
                                ),
                                backgroundColor: AppColors.success,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                            Navigator.pop(context);
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Failed to cancel request: $e'),
                                backgroundColor: AppColors.error,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                          shadowColor: AppColors.error.withOpacity(0.3),
                        ),
                        child: const Text(
                          'Cancel Request',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LeaveTypeData {
  final String name;
  final IconData icon;
  final Color color;
  final int maxDays;

  _LeaveTypeData(this.name, this.icon, this.color, this.maxDays);
}
