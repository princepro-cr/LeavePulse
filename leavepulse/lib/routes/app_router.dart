import 'package:flutter/material.dart';
import 'package:leavepulse/views/apply_leave_screen.dart';
import 'package:leavepulse/views/approval_screen.dart';
import 'package:leavepulse/views/employee_dashboard_screen.dart';
import 'package:leavepulse/views/leave_details_screen.dart';
import 'package:leavepulse/views/leave_history_screen.dart';
import 'package:leavepulse/views/profile_screen.dart';
import '../models/employee.dart';
import '../models/leave_request.dart';
import '../screens/welcome_screen.dart';
import '../screens/login_screen.dart';
import '../screens/reports_screen.dart';
 import '../screens/change_password_screen.dart'; // ADD CHANGE PASSWORD IMPORT

class AppRoutes {
  static const String welcome = '/welcome';
  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String applyLeave = '/apply-leave';
  static const String approval = '/approval';
  static const String leaveDetails = '/leave-details';
  static const String leaveHistory = '/leave-history';
  static const String reports = '/reports';
  static const String assignLeaveBalance = '/assign-leave-balance';
  static const String profile = '/profile'; // ADD PROFILE ROUTE
  static const String changePassword = '/change-password'; // ADD CHANGE PASSWORD ROUTE

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case welcome:
        return MaterialPageRoute(builder: (_) => WelcomeScreen());

      case login:
        return MaterialPageRoute(builder: (_) => LoginScreen());

      case dashboard:
        final employee = settings.arguments as Employee;
        return MaterialPageRoute(builder: (_) => EmployeeDashboard(employee: employee));

      case applyLeave:
        final args = settings.arguments as Map<String, dynamic>;
        final employee = args['employee'] as Employee;

        // Convert leaveBalances safely
        Map<String, int> leaveBalances = {};
        if (args['leaveAssignments'] != null) {
          final raw = args['leaveAssignments'] as Map;
          leaveBalances = raw.map((key, value) => MapEntry(key.toString(), value as int));
        }

        return MaterialPageRoute(
          builder: (_) => ApplyLeaveScreen(
            employee: employee,
            leaveBalances: leaveBalances,
          ),
        );

      case approval:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => ApprovalScreen(
            request: args['request'] as LeaveRequest,
            approver: args['approver'] as Employee,
          ),
        );

      case leaveDetails:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => LeaveDetailsScreen(
            request: args['request'] as LeaveRequest,
            employee: args['employee'] as Employee,
          ),
        );

      case leaveHistory:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => LeaveHistoryScreen(
            employee: args['employee'] as Employee,
            leaveRequests: args['leaveRequests'] as List<LeaveRequest>,
          ),
        );

      case reports:
        final args = settings.arguments as Map<String, dynamic>;
        return MaterialPageRoute(
          builder: (_) => ReportsScreen(
            employee: args['employee'] as Employee,
            leaveRequests: args['leaveRequests'] as List<LeaveRequest>,
          ),
        );

      case profile: // ADD PROFILE CASE
        final employee = settings.arguments as Employee;
        return MaterialPageRoute(
          builder: (_) => ProfileScreen(employee: employee),
        );

      case changePassword: // ADD CHANGE PASSWORD CASE
        return MaterialPageRoute(
          builder: (_) => ChangePasswordScreen(),
        );

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }

  static Future<T?> pushNamed<T extends Object?>(BuildContext context, String routeName, {Object? arguments}) {
    return Navigator.pushNamed<T>(context, routeName, arguments: arguments);
  }

  static Future<T?> pushReplacementNamed<T extends Object?, TO extends Object?>(BuildContext context, String routeName, {TO? result, Object? arguments}) {
    return Navigator.pushReplacementNamed<T, TO>(context, routeName, arguments: arguments, result: result);
  }

  static Future<T?> pushNamedAndRemoveUntil<T extends Object?>(BuildContext context, String routeName, {Object? arguments}) {
    return Navigator.pushNamedAndRemoveUntil<T>(
      context, 
      routeName, 
      (route) => false,
      arguments: arguments,
    );
  }

  static void pop<T extends Object?>(BuildContext context, [T? result]) {
    Navigator.pop(context, result);
  }
}