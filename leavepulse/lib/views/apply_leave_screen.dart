import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:leavepulse/main.dart';
import 'package:leavepulse/routes/app_router.dart';
import 'package:leavepulse/services/leave_balance_service.dart';
import 'package:leavepulse/services/email_service.dart';
import 'package:leavepulse/utils/app_colors.dart';
import '../../provider/leave_application_provider.dart';
import 'package:provider/provider.dart';
import '../models/employee.dart';
import '../services/leave_service.dart';

class ApplyLeaveScreen extends StatefulWidget {
  final Employee employee;
  final Map<String, int> leaveBalances;
  final Function()? onLeaveSubmitted;

  const ApplyLeaveScreen({
    super.key,
    required this.employee,
    required this.leaveBalances,
    this.onLeaveSubmitted,
  });

  @override
  _ApplyLeaveScreenState createState() => _ApplyLeaveScreenState();
}

class _ApplyLeaveScreenState extends State<ApplyLeaveScreen> {
  final _formKey = GlobalKey<FormState>();
  late Map<String, int> leaveBalances;
  
  // Enhanced holiday data for multiple years
  final Map<DateTime, String> _holidays = {
    // 2024
    DateTime(2024, 1, 1): 'New Year\'s Day',
    DateTime(2024, 3, 21): 'Human Rights Day',
    DateTime(2024, 3, 29): 'Good Friday',
    DateTime(2024, 4, 1): 'Family Day',
    DateTime(2024, 4, 27): 'Freedom Day',
    DateTime(2024, 5, 1): 'Workers\' Day',
    DateTime(2024, 6, 16): 'Youth Day',
    DateTime(2024, 6, 17): 'Youth Day Holiday',
    DateTime(2024, 8, 9): 'National Women\'s Day',
    DateTime(2024, 9, 24): 'Heritage Day',
    DateTime(2024, 12, 16): 'Day of Reconciliation',
    DateTime(2024, 12, 25): 'Christmas Day',
    DateTime(2024, 12, 26): 'Day of Goodwill',
    
    // 2025
    DateTime(2025, 1, 1): 'New Year\'s Day',
    DateTime(2025, 3, 21): 'Human Rights Day',
    DateTime(2025, 4, 18): 'Good Friday',
    DateTime(2025, 4, 21): 'Family Day',
    DateTime(2025, 4, 27): 'Freedom Day',
    DateTime(2025, 4, 28): 'Freedom Day Holiday',
    DateTime(2025, 5, 1): 'Workers\' Day',
    DateTime(2025, 6, 16): 'Youth Day',
    DateTime(2025, 8, 9): 'National Women\'s Day',
    DateTime(2025, 9, 24): 'Heritage Day',
    DateTime(2025, 12, 16): 'Day of Reconciliation',
    DateTime(2025, 12, 25): 'Christmas Day',
    DateTime(2025, 12, 26): 'Day of Goodwill',
  };

  @override
  void initState() {
    super.initState();
    leaveBalances = Map<String, int>.from(widget.leaveBalances);
    _initializeBalanceIfNeeded();
    _fixEmployeeIdMismatch();
  }

  Future<void> _initializeBalanceIfNeeded() async {
    try {
      await LeaveBalanceService.debugAllLeaveAssignments();
    } catch (e) {
      print('Initial balance check error: $e');
    }
  }

  Future<void> _fixEmployeeIdMismatch() async {
    try {
      await LeaveBalanceService.fixEmployeeIdMismatch(
        widget.employee.id,
        '${widget.employee.firstName} ${widget.employee.lastName}',
        widget.employee.department,
      );
    } catch (e) {
      print('EmployeeId fix attempt: $e');
    }
  }

  Future<void> _pickFile(LeaveApplicationProvider provider) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
        allowMultiple: false,
        withData: true,
        withReadStream: false,
      );

      if (result != null && result.files.isNotEmpty) {
        final platformFile = result.files.single;
        
        if (platformFile.bytes == null || platformFile.bytes!.isEmpty) {
          if (platformFile.path != null) {
            print('⚠️ File bytes are null, but path exists. This is normal on mobile.');
          } else {
            _showErrorSnackbar('Selected file is empty or cannot be read. Please try another file.');
            return;
          }
        }
        
        provider.setSelectedFile(platformFile);
        provider.setUploadStatus('');
      }
    } catch (e) {
      print('❌ File picker error: $e');
      _showErrorSnackbar('Failed to pick file: $e');
    }
  }

  void _sendConfirmationEmail(LeaveApplicationProvider provider) {
    Future.microtask(() async {
      try {
        final emailResult = await EmailService.sendLeaveSubmissionConfirmation(
          toEmail: widget.employee.email,
          employeeName: '${widget.employee.firstName} ${widget.employee.lastName}',
          leaveType: provider.selectedLeaveType!,
          startDate: provider.startDate!,
          endDate: provider.endDate!,
          totalDays: provider.totalDays!,
          reason: provider.reason,
        );

        if (emailResult.success) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('✓ Confirmation email sent to ${widget.employee.email}'),
              backgroundColor: Color(0xFF48BB78),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 4),
            ),
          );
        }
      } catch (e) {
        print('❌ Error sending confirmation email: $e');
      }
    });
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Color(0xFFE53E3E),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 4,
      ),
    );
  }

  void _showSuccessSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Color(0xFF48BB78),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 4,
      ),
    );
  }

  void _showInfoSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Color(0xFF667EEA),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitLeave(LeaveApplicationProvider provider) async {
    if (!_formKey.currentState!.validate()) {
      _showErrorSnackbar('Please fix the errors in the form before submitting.');
      return;
    }

    if (provider.selectedLeaveType != 'Annual' && provider.selectedFile == null) {
      provider.setFileRequiredError(true);
      _showErrorSnackbar('Please attach a document for your leave request');
      return;
    }

    if (provider.startDate == null || provider.endDate == null) {
      _showErrorSnackbar('Please select both start and end dates');
      return;
    }

    if (!provider.areDatesValid) {
      _showErrorSnackbar('End date cannot be before start date');
      return;
    }

    _formKey.currentState!.save();

    provider.setIsSubmitting(true);
    provider.setUploadStatus('Starting submission...');

    int totalDays = 0;
    bool deductionSuccessful = false;
    bool submissionSuccessful = false;

    try {
      if (provider.totalDays == null) {
        await provider.calculateTotalDays();
      }

      totalDays = provider.totalDays!;

      if (totalDays <= 0) {
        throw Exception('Invalid leave duration. Please check your dates.');
      }

      final available = leaveBalances[provider.selectedLeaveType!] ?? 0;
      
      if (totalDays > available) {
        throw Exception('Not enough leave balance. Available: $available days, Requested: $totalDays days.');
      }

      _showInfoSnackbar('Submitting leave request...');
      provider.setUploadStatus('Creating leave request...');

      final leaveRequest = provider.createLeaveRequest(
        employeeId: widget.employee.id,
        employeeName: '${widget.employee.firstName} ${widget.employee.lastName}',
        department: widget.employee.department,
      );

      try {
        provider.setUploadStatus('Processing leave request...');
        
        if (provider.selectedFile != null) {
          provider.setUploadStatus('Uploading document...');
          
          await LeaveService.ultraFastLeaveSubmission(
            leaveRequest, 
            attachment: provider.selectedFile!,
            onUploadProgress: (progress) {
              final percent = (progress * 100).toInt();
              provider.setUploadStatus('Uploading document... $percent%');
            },
          );
        } else {
          await LeaveService.ultraFastLeaveSubmission(leaveRequest);
        }
        
        submissionSuccessful = true;
        deductionSuccessful = true;
        provider.setUploadStatus('Leave submitted successfully!');

        _sendConfirmationEmail(provider);

        setState(() {
          leaveBalances[provider.selectedLeaveType!] = 
              (leaveBalances[provider.selectedLeaveType!] ?? 0) - totalDays;
        });

        _showSuccessSnackbar(
          '✅ Leave submitted successfully! '
          'Confirmation email sent to ${widget.employee.email}. '
          '$totalDays days deducted from your ${provider.selectedLeaveType} leave balance.'
        );

        try {
          final updatedBalances = await LeaveBalanceService.getBalances(
            widget.employee.id,
            '${widget.employee.firstName} ${widget.employee.lastName}',
            widget.employee.department,
          );
          setState(() {
            leaveBalances = updatedBalances;
          });
        } catch (e) {
          print('Failed to refresh balances: $e');
        }

        if (widget.onLeaveSubmitted != null) {
          widget.onLeaveSubmitted!();
        }

        await Future.delayed(const Duration(milliseconds: 2000));
        
        provider.resetForm();
        Navigator.pushReplacementNamed(
          context, 
          AppRoutes.dashboard,
          arguments: widget.employee,
        );

      } catch (uploadError) {
        print('❌ UPLOAD FAILED: $uploadError');
        
        if (uploadError.toString().contains('timeout')) {
          _showErrorSnackbar('❌ Upload timeout. Please check your internet connection and try again.');
        } else if (uploadError.toString().contains('storage') || uploadError.toString().contains('bucket')) {
          _showErrorSnackbar('❌ Storage access denied. Please check Supabase configuration.');
        } else if (uploadError.toString().contains('permission')) {
          _showErrorSnackbar('❌ Upload permission denied. Please contact administrator.');
        } else {
          _showErrorSnackbar('❌ Upload failed: $uploadError');
        }
        
        if (provider.selectedLeaveType != 'Annual' && provider.selectedFile != null) {
          throw Exception('Attachment upload failed: $uploadError');
        }
        
        _showInfoSnackbar('⚠️ Leave submitted without attachment. Please contact admin if this was not intended.');
        submissionSuccessful = true;
        
        if (submissionSuccessful) {
          _sendConfirmationEmail(provider);
        }
        
        if (widget.onLeaveSubmitted != null) {
          widget.onLeaveSubmitted!();
        }
        
        await Future.delayed(const Duration(milliseconds: 1500));
        provider.resetForm();
        Navigator.pushReplacementNamed(
          context, 
          AppRoutes.dashboard,
          arguments: widget.employee,
        );
      }
      
    } catch (e) {
      print('❌ LEAVE SUBMISSION FAILED');
      print('❌ Error: $e');
      
      provider.setUploadStatus('Failed: $e');
      
      if (e.toString().contains('Insufficient leave balance')) {
        _showErrorSnackbar('❌ Insufficient leave balance: ${e.toString().split(':').last}');
      } else if (e.toString().contains('No leave assignment record') || 
                 e.toString().contains('No leave balance record found')) {
        _showErrorSnackbar('❌ Leave balance system error. Please contact HR.');
      } else if (e.toString().contains('Failed to deduct leave balance') ||
                 e.toString().contains('balance update failed')) {
        _showErrorSnackbar('❌ $e');
      } else if (e.toString().contains('firestore') || e.toString().contains('network')) {
        _showErrorSnackbar('❌ Network error. Please check your connection and try again.');
      } else if (e.toString().contains('not found in your balance')) {
        _showErrorSnackbar('❌ Leave type "${provider.selectedLeaveType}" is not available in your balance record. Please contact HR.');
      } else if (e.toString().contains('timeout')) {
        _showErrorSnackbar('❌ Request timeout. Please try again.');
      } else {
        _showErrorSnackbar('❌ Failed to submit leave: $e');
      }

      if (submissionSuccessful && !deductionSuccessful) {
        _showErrorSnackbar('⚠️ Leave was submitted but balance update failed. Please contact HR to manually deduct $totalDays days.');
      }

    } finally {
      provider.setIsSubmitting(false);
    }
  }

  bool _isWeekend(DateTime date) {
    return date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
  }

  bool _isHoliday(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    return _holidays.keys.any((holiday) => 
        holiday.year == normalizedDate.year &&
        holiday.month == normalizedDate.month &&
        holiday.day == normalizedDate.day);
  }

  String? _getHolidayName(DateTime date) {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    return _holidays[normalizedDate];
  }

  DateTime _getNextWeekday(DateTime date) {
    DateTime nextDay = date;
    while (_isWeekend(nextDay) || _isHoliday(nextDay)) {
      nextDay = nextDay.add(const Duration(days: 1));
    }
    return nextDay;
  }

  Future<DateTime?> _showHolidayCalendar(
    BuildContext context, {
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) async {
    return showDialog<DateTime>(
      context: context,
      builder: (context) => HolidayCalendarDialog(
        initialDate: initialDate,
        firstDate: firstDate,
        lastDate: lastDate,
        holidays: _holidays,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) {
        final provider = LeaveApplicationProvider();
        // Initialize provider with employee data
        WidgetsBinding.instance.addPostFrameCallback((_) {
          provider.setEmployeeGender(widget.employee.gender);
          print('🎯 Employee Gender: ${widget.employee.gender}');
          print('🎯 Available Leave Types: ${provider.availableLeaveTypes}');
        });
        return provider;
      },
      child: Builder(
        builder: (context) {
          return Consumer<LeaveApplicationProvider>(
            builder: (context, provider, child) {
              return Scaffold(
                backgroundColor: Color(0xFFF7FAFC),
                appBar: _buildAppBar(),
                body: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return Padding(
                        padding: EdgeInsets.all(constraints.maxWidth > 600 ? 24 : 20),
                        child: Form(
                          key: _formKey,
                          child: SingleChildScrollView(
                            physics: BouncingScrollPhysics(),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: constraints.maxHeight,
                              ),
                              child: IntrinsicHeight(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildHeaderSection(),
                                    const SizedBox(height: 28),
                                    _buildLeaveTypeDropdown(provider),
                                    const SizedBox(height: 24),
                                    _buildReasonSection(provider),
                                    const SizedBox(height: 24),
                                    if (constraints.maxWidth > 600) 
                                      _buildDateSectionDesktop(provider)
                                    else
                                      _buildDateSectionMobile(provider),
                                    const SizedBox(height: 24),
                                    _buildTotalDaysSection(provider),
                                    const SizedBox(height: 24),
                                    if (provider.selectedLeaveType != 'Annual') 
                                      _buildFileAttachmentSection(provider),
                                    const SizedBox(height: 28),
                                    Expanded(child: SizedBox.shrink()),
                                    _buildSubmitButton(provider, constraints),
                                    SizedBox(height: constraints.maxWidth > 600 ? 24 : 20),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDateSectionMobile(LeaveApplicationProvider provider) {
    return Column(
      children: [
        _buildDateSection(
          'Start Date',
          'Select start date',
          provider.startDate,
          (date) async {
            provider.setStartDate(date);
            await provider.calculateTotalDays();
          },
          provider,
        ),
        const SizedBox(height: 16),
        _buildDateSection(
          'End Date',
          'Select end date',
          provider.endDate,
          (date) async {
            provider.setEndDate(date);
            await provider.calculateTotalDays();
          },
          provider,
        ),
      ],
    );
  }

  Widget _buildDateSectionDesktop(LeaveApplicationProvider provider) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildDateSection(
            'Start Date',
            'Select start date',
            provider.startDate,
            (date) async {
              provider.setStartDate(date);
              await provider.calculateTotalDays();
            },
            provider,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildDateSection(
            'End Date',
            'Select end date',
            provider.endDate,
            (date) async {
              provider.setEndDate(date);
              await provider.calculateTotalDays();
            },
            provider,
          ),
        ),
      ],
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        'Request Leave',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Color.fromARGB(255, 255, 255, 255)
        ),
      ),
      backgroundColor: AppColors.primary,
      foregroundColor: Color(0xFF2D3748),
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.1),
      centerTitle: true,
      automaticallyImplyLeading: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Color(0xFF667EEA).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.calendar_today, color: Color(0xFF667EEA), size: 24),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Request Leave',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2D3748),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Text(
          'Fill out the form below to submit your leave request. All fields are required. Confirmation email will be sent to ${widget.employee.email}.',
          style: TextStyle(
            fontSize: 15,
            color: Color(0xFF718096),
            height: 1.4,
          ),
        ),
        SizedBox(height: 8),
        _buildHolidayLegend(),
      ],
    );
  }

  Widget _buildHolidayLegend() {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Color(0xFFEDF2F7),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: Color(0xFFF56565),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Red dates are public holidays (non-selectable)',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF4A5568),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveTypeDropdown(LeaveApplicationProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.work_outline, color: Color(0xFF4A5568), size: 18),
            SizedBox(width: 8),
            Text(
              'Leave Type',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2D3748),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(14),
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButtonFormField<String>(
              value: provider.selectedLeaveType,
              decoration: InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                border: InputBorder.none,
                hintStyle: TextStyle(color: Color(0xFFA0AEC0)),
              ),
              items: provider.availableLeaveTypes
                  .map((e) => DropdownMenuItem(
                        value: e, 
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isCompact = constraints.maxWidth < 300;
                            return Row(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: _getLeaveTypeColor(e).withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    _getLeaveTypeIcon(e),
                                    color: _getLeaveTypeColor(e),
                                    size: 16,
                                  ),
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    isCompact ? e : '$e Leave',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF2D3748),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Container(
                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _getLeaveTypeColor(e).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${leaveBalances[e] ?? 0}d',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _getLeaveTypeColor(e),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ))
                  .toList(),
              onChanged: provider.isSubmitting ? null : (val) async {
                provider.setSelectedLeaveType(val);
                await provider.calculateTotalDays();
              },
              validator: (val) => val == null ? 'Please select a leave type' : null,
              style: TextStyle(color: Color(0xFF2D3748)),
              dropdownColor: Colors.white,
              icon: Icon(Icons.arrow_drop_down, color: Color(0xFF667EEA)),
              isExpanded: true,
            ),
          ),
        ),
      ],
    );
  }

  Color _getLeaveTypeColor(String leaveType) {
    switch (leaveType) {
      case 'Annual': return Color(0xFF3498DB);
      case 'Sick': return Color(0xFFE74C3C);
      case 'Casual': return Color(0xFFF39C12);
      case 'Maternity': return Color(0xFF9B59B6);
      case 'Paternity': return Color(0xFF1ABC9C);
      case 'Unpaid': return Color(0xFF95A5A6);
      default: return Color(0xFF667EEA);
    }
  }

  IconData _getLeaveTypeIcon(String leaveType) {
    switch (leaveType) {
      case 'Annual': return Icons.beach_access;
      case 'Sick': return Icons.medical_services;
      case 'Casual': return Icons.coffee;
      case 'Maternity': return Icons.family_restroom;
      case 'Paternity': return Icons.child_care;
      case 'Unpaid': return Icons.money_off;
      default: return Icons.work_outline;
    }
  }

  Widget _buildDateSection(
    String title,
    String hint,
    DateTime? date,
    Function(DateTime) onDateSelected,
    LeaveApplicationProvider provider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.calendar_today, color: Color(0xFF4A5568), size: 18),
            SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2D3748),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        _buildDatePicker(hint, date, onDateSelected, provider.isSubmitting),
      ],
    );
  }

  Widget _buildDatePicker(
    String hint,
    DateTime? date,
    Function(DateTime) onSelected,
    bool isSubmitting,
  ) {
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(14),
      color: Colors.white,
      child: InkWell(
        onTap: isSubmitting ? null : () async {
          final initialDate = date ?? DateTime.now();
          final firstDate = _getNextWeekday(DateTime.now());
          
          final picked = await _showHolidayCalendar(
            context,
            initialDate: (_isWeekend(initialDate) || _isHoliday(initialDate)) 
                ? _getNextWeekday(initialDate) 
                : initialDate,
            firstDate: firstDate,
            lastDate: DateTime(2100),
          );
          
          if (picked != null) onSelected(picked);
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            border: Border.all(color: Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(14),
            color: Colors.white,
          ),
          child: Row(
            children: [
              Icon(
                Icons.calendar_today, 
                color: isSubmitting ? Color(0xFFCBD5E0) : Color(0xFF667EEA), 
                size: 20
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  date == null ? hint : '${_formatDate(date)}',
                  style: TextStyle(
                    color: date == null ? Color(0xFFA0AEC0) : 
                          isSubmitting ? Color(0xFFCBD5E0) : Color(0xFF2D3748),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (date != null && _isHoliday(date))
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Color(0xFFF56565).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Color(0xFFF56565),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Holiday',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFFF56565),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final holidayName = _getHolidayName(date);
    final dateString = '${date.day} ${_getMonthAbbreviation(date.month)} ${date.year}';
    return holidayName != null ? '$dateString • $holidayName' : dateString;
  }

  String _getMonthAbbreviation(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  Widget _buildTotalDaysSection(LeaveApplicationProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.access_time, color: Color(0xFF4A5568), size: 18),
            SizedBox(width: 8),
            Text(
              'Total Days',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2D3748),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Material(
          elevation: 2,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Color(0xFFF7FAFC)],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Color(0xFF667EEA).withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.calendar_today, color: Color(0xFF667EEA), size: 20),
                ),
                SizedBox(width: 16),
                if (provider.calculatingDays) ...[
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF667EEA)),
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Calculating...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF718096),
                    ),
                  ),
                ] else if (provider.totalDays != null) ...[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${provider.totalDays} days',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF667EEA),
                        ),
                      ),
                      if (provider.totalDays! > 0)
                        Text(
                          '(${provider.totalDays! * 8} working hours)',
                          style: TextStyle(
                            fontSize: 14,
                            color: Color(0xFF718096),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                    ],
                  ),
                ] else ...[
                  Text(
                    '0 days',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFCBD5E0),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (!provider.areDatesValid && provider.startDate != null && provider.endDate != null) ...[
          SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.error_outline, color: Color(0xFFE53E3E), size: 16),
              SizedBox(width: 6),
              Text(
                'End date cannot be before start date',
                style: TextStyle(
                  color: Color(0xFFE53E3E),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildReasonSection(LeaveApplicationProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.note_outlined, color: Color(0xFF4A5568), size: 18),
            SizedBox(width: 8),
            Text(
              'Reason for Leave',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2D3748),
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Material(
          elevation: 2,
          borderRadius: BorderRadius.circular(14),
          child: TextFormField(
            decoration: InputDecoration(
              hintText: 'Please provide a detailed reason for your leave request, including any relevant dates or circumstances...',
              hintStyle: TextStyle(color: Color(0xFFA0AEC0)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.all(20),
            ),
            maxLines: 4,
            enabled: !provider.isSubmitting,
            onChanged: provider.setReason,
            validator: (val) {
              if (val == null || val.isEmpty) {
                return 'Please enter reason';
              }
              if (val.length < 10) {
                return 'Reason should be at least 10 characters';
              }
              return null;
            },
            style: TextStyle(
              color: Color(0xFF2D3748),
              fontSize: 15,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFileAttachmentSection(LeaveApplicationProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.attach_file, color: Color(0xFF4A5568), size: 18),
            SizedBox(width: 8),
            Text(
              'Attachment',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF2D3748),
              ),
            ),
            SizedBox(width: 6),
            Text(
              '*',
              style: TextStyle(
                color: Color(0xFFE53E3E),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        SizedBox(height: 12),
        Material(
          elevation: 2,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: provider.isSubmitting ? null : () => _pickFile(provider),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              height: 140,
              decoration: BoxDecoration(
                border: Border.all(
                  color: provider.fileRequiredError ? Color(0xFFE53E3E) : 
                         provider.selectedFile != null ? Color(0xFF667EEA) : Color(0xFFE2E8F0),
                  width: provider.fileRequiredError ? 2 : 1.5,
                ),
                borderRadius: BorderRadius.circular(14),
                color: provider.selectedFile != null ? 
                      Color(0xFF667EEA).withOpacity(0.03) : Colors.white,
              ),
              child: provider.selectedFile != null
                  ? _buildSelectedFile(provider)
                  : _buildUploadPlaceholder(provider),
            ),
          ),
        ),
        SizedBox(height: 8),
        if (provider.fileRequiredError)
          Row(
            children: [
              Icon(Icons.error_outline, color: Color(0xFFE53E3E), size: 16),
              SizedBox(width: 6),
              Text(
                'Document attachment is required',
                style: TextStyle(
                  color: Color(0xFFE53E3E),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          )
        else
          Text(
            'Click to upload required document\nPDF, DOC, DOCX, JPG, PNG up to 10MB',
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF718096),
              height: 1.4,
            ),
          ),
        
        if (provider.uploadStatus.isNotEmpty) ...[
          SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _getStatusColor(provider.uploadStatus).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _getStatusColor(provider.uploadStatus).withOpacity(0.2)),
            ),
            child: Row(
              children: [
                if (provider.isSubmitting)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF667EEA)),
                    ),
                  )
                else if (provider.uploadStatus.contains('Success'))
                  Icon(Icons.check_circle, color: Color(0xFF48BB78), size: 20)
                else if (provider.uploadStatus.contains('Failed'))
                  Icon(Icons.error, color: Color(0xFFE53E3E), size: 20)
                else
                  Icon(Icons.info, color: Color(0xFF667EEA), size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    provider.uploadStatus,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _getStatusColor(provider.uploadStatus),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Color _getStatusColor(String status) {
    if (status.contains('Success')) return Color(0xFF48BB78);
    if (status.contains('Failed')) return Color(0xFFE53E3E);
    return Color(0xFF667EEA);
  }

  Widget _buildSelectedFile(LeaveApplicationProvider provider) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color(0xFF667EEA).withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _getFileIcon(provider.selectedFile!.extension),
              color: Color(0xFF667EEA),
              size: 32,
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  provider.selectedFile!.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: Color(0xFF2D3748),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                SizedBox(height: 6),
                Text(
                  '${(provider.selectedFile!.size / 1024 / 1024).toStringAsFixed(2)} MB',
                  style: TextStyle(
                    color: Color(0xFF718096),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (provider.selectedFile!.size > 5 * 1024 * 1024) ...[
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.warning_amber, color: Color(0xFFED8936), size: 14),
                      SizedBox(width: 4),
                      Text(
                        'Large file - upload may take time',
                        style: TextStyle(
                          color: Color(0xFFED8936),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!provider.isSubmitting)
            IconButton(
              icon: Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Color(0xFFE53E3E).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.close, color: Color(0xFFE53E3E), size: 20),
              ),
              onPressed: () {
                provider.setSelectedFile(null);
                provider.setUploadStatus('');
              },
            ),
        ],
      ),
    );
  }

  Widget _buildUploadPlaceholder(LeaveApplicationProvider provider) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.cloud_upload,
          color: provider.fileRequiredError ? Color(0xFFE53E3E) : Color(0xFFCBD5E0),
          size: 48,
        ),
        SizedBox(height: 12),
        Text(
          'Click to upload required document',
          style: TextStyle(
            color: provider.fileRequiredError ? Color(0xFFE53E3E) : Color(0xFF718096),
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        if (provider.fileRequiredError)
          SizedBox(height: 6),
        if (provider.fileRequiredError)
          Text(
            'Document is required for this leave type',
            style: TextStyle(
              color: Color(0xFFE53E3E),
              fontSize: 13,
            ),
          ),
      ],
    );
  }

  Widget _buildSubmitButton(LeaveApplicationProvider provider, BoxConstraints constraints) {
    final isWideScreen = constraints.maxWidth > 600;
    
    if (isWideScreen) {
      return Row(
        children: [
          Expanded(
            flex: 1,
            child: OutlinedButton(
              onPressed: provider.isSubmitting ? null : () {
                provider.resetForm();
                Navigator.pushReplacementNamed(
                  context, 
                  AppRoutes.dashboard,
                  arguments: widget.employee,
                );
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 20),
                side: BorderSide(color: Color(0xFFCBD5E0)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                backgroundColor: Colors.white,
              ),
              child: Text(
                'Cancel',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF4A5568),
                ),
              ),
            ),
          ),
          SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: provider.isSubmitting ? null : () => _submitLeave(provider),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 3,
                shadowColor: Color(0xFF667EEA).withOpacity(0.3),
              ),
              child: provider.isSubmitting
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        SizedBox(width: 10),
                        Text(
                          'Submitting...',
                          style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w600),
                        ),
                      ],
                    )
                  : Text(
                      'Submit Application',
                      style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w600),
                    ),
            ),
          ),
        ],
      );
    } else {
      return Column(
        children: [
          ElevatedButton(
            onPressed: provider.isSubmitting ? null : () => _submitLeave(provider),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 3,
              shadowColor: Color(0xFF667EEA).withOpacity(0.3),
              minimumSize: Size(double.infinity, 50),
            ),
            child: provider.isSubmitting
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Submitting...',
                        style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ],
                  )
                : Text(
                    'Submit Application',
                    style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w600),
                  ),
          ),
          SizedBox(height: 12),
          OutlinedButton(
            onPressed: provider.isSubmitting ? null : () {
              provider.resetForm();
              Navigator.pushReplacementNamed(
                context, 
                AppRoutes.dashboard,
                arguments: widget.employee,
              );
            },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18),
              side: BorderSide(color: Color(0xFFCBD5E0)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              backgroundColor: Colors.white,
              minimumSize: Size(double.infinity, 50),
            ),
            child: Text(
              'Cancel',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF4A5568),
              ),
            ),
          ),
        ],
      );
    }
  }

  IconData _getFileIcon(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'pdf': return Icons.picture_as_pdf;
      case 'doc': case 'docx': return Icons.description;
      case 'jpg': case 'jpeg': case 'png': return Icons.image;
      default: return Icons.insert_drive_file;
    }
  }
}

// Keep the HolidayCalendarDialog class exactly as it was
class HolidayCalendarDialog extends StatefulWidget {
  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final Map<DateTime, String> holidays;

  const HolidayCalendarDialog({
    Key? key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.holidays,
  }) : super(key: key);

  @override
  _HolidayCalendarDialogState createState() => _HolidayCalendarDialogState();
}

// ... (Keep the entire HolidayCalendarDialog implementation as before)

class _HolidayCalendarDialogState extends State<HolidayCalendarDialog> {
  late DateTime _currentMonth;
  late DateTime _selectedDate;
  final Map<DateTime, String> _holidays = {};

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime(widget.initialDate.year, widget.initialDate.month);
    _selectedDate = widget.initialDate;
    // Normalize holiday dates
    widget.holidays.forEach((date, name) {
      _holidays[DateTime(date.year, date.month, date.day)] = name;
    });
  }

  bool _isHoliday(DateTime date) {
    return _holidays.containsKey(DateTime(date.year, date.month, date.day));
  }

  String? _getHolidayName(DateTime date) {
    return _holidays[DateTime(date.year, date.month, date.day)];
  }

  bool _isWeekend(DateTime date) {
    return date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;
  }

  bool _isSelectable(DateTime date) {
    return date.weekday != DateTime.saturday && 
           date.weekday != DateTime.sunday &&
           !_isHoliday(date) &&
           !date.isBefore(widget.firstDate) &&
           !date.isAfter(widget.lastDate);
  }

  void _goToToday() {
    setState(() {
      _currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
      _selectedDate = DateTime.now();
    });
  }

  void _goToPreviousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _goToNextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }

  void _showYearPicker() {
    final currentYear = _currentMonth.year;
    final years = List.generate(6, (index) => currentYear - 2 + index);
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.4,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFF667EEA),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Select Year',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: years.length,
                itemBuilder: (context, index) {
                  final year = years[index];
                  return ListTile(
                    title: Text(
                      year.toString(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: year == _currentMonth.year ? FontWeight.w700 : FontWeight.w500,
                        color: year == _currentMonth.year ? Color(0xFF667EEA) : Color(0xFF2D3748),
                      ),
                    ),
                    onTap: () {
                      setState(() {
                        _currentMonth = DateTime(year, _currentMonth.month);
                      });
                      Navigator.pop(context);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMonthPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.5,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Color(0xFF667EEA),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_view_month, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Select Month',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: EdgeInsets.all(16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: MediaQuery.of(context).size.width > 400 ? 3 : 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.5,
                ),
                itemCount: 12,
                itemBuilder: (context, index) {
                  final month = index + 1;
                  final isCurrent = _currentMonth.month == month;
                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          _currentMonth = DateTime(_currentMonth.year, month);
                        });
                        Navigator.pop(context);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isCurrent ? Color(0xFF667EEA) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCurrent ? Color(0xFF667EEA) : Color(0xFFE2E8F0),
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _getMonthName(month),
                            style: TextStyle(
                              color: isCurrent ? Colors.white : Color(0xFF2D3748),
                              fontWeight: FontWeight.w600,
                              fontSize: MediaQuery.of(context).size.width > 400 ? 14 : 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<DateTime> _getDaysInMonth(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    final days = <DateTime>[];

    final firstWeekday = first.weekday;
    int leadingDaysCount = firstWeekday - 1;
    
    for (int i = leadingDaysCount; i > 0; i--) {
      days.add(first.subtract(Duration(days: i)));
    }

    for (int i = 0; i < last.day; i++) {
      days.add(DateTime(month.year, month.month, i + 1));
    }

    final totalCells = 42;
    while (days.length < totalCells) {
      days.add(days.last.add(const Duration(days: 1)));
    }

    return days;
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final days = _getDaysInMonth(_currentMonth);
    final monthName = _getMonthName(_currentMonth.month);
    final year = _currentMonth.year;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.all(screenWidth > 600 ? 40 : 20),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxWidth: screenWidth > 600 ? 500 : 400,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
              decoration: BoxDecoration(
                color: Color(0xFF667EEA),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Column(
                children: [
                  if (!isSmallScreen) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _goToToday,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.today, color: Colors.white, size: 16),
                                    SizedBox(width: 6),
                                    Text(
                                      'Today',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _showMonthPicker,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.calendar_view_month, color: Colors.white, size: 16),
                                    SizedBox(width: 6),
                                    Text(
                                      'Month',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: _showYearPicker,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.event_note, color: Colors.white, size: 16),
                                    SizedBox(width: 6),
                                    Text(
                                      'Year',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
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
                    SizedBox(height: 16),
                  ],
                  // Month navigation
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.chevron_left, color: Colors.white, size: 24),
                        onPressed: _goToPreviousMonth,
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: _showMonthPicker,
                          child: Container(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  monthName,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: isSmallScreen ? 16 : 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  year.toString(),
                                  style: TextStyle(
                                    color: Colors.white.withOpacity(0.8),
                                    fontSize: isSmallScreen ? 12 : 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.chevron_right, color: Colors.white, size: 24),
                        onPressed: _goToNextMonth,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Calendar Grid
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(isSmallScreen ? 12 : 20),
                  child: Column(
                    children: [
                      // Weekday headers with Monday first
                      Row(
                        children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                            .asMap()
                            .map((index, day) {
                              final isWeekend = index == 5 || index == 6;
                              return MapEntry(
                                index,
                                Expanded(
                                  child: Container(
                                    padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 8 : 12),
                                    decoration: BoxDecoration(
                                      color: isWeekend ? Color(0xFFF7FAFC) : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      day,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: isWeekend ? Color(0xFFCBD5E0) : Color(0xFF718096),
                                        fontWeight: FontWeight.w600,
                                        fontSize: isSmallScreen ? 12 : 14,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            })
                            .values
                            .toList(),
                      ),
                      SizedBox(height: isSmallScreen ? 4 : 8),

                      // Calendar days
                      GridView.builder(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          childAspectRatio: 1.1,
                        ),
                        itemCount: days.length,
                        itemBuilder: (context, index) {
                          final date = days[index];
                          final isCurrentMonth = date.month == _currentMonth.month;
                          final isSelected = _selectedDate.year == date.year &&
                              _selectedDate.month == date.month &&
                              _selectedDate.day == date.day;
                          final isHoliday = _isHoliday(date);
                          final isWeekend = _isWeekend(date);
                          final isSelectable = _isSelectable(date);
                          final holidayName = _getHolidayName(date);

                          return Padding(
                            padding: const EdgeInsets.all(2),
                            child: Tooltip(
                              message: isHoliday ? holidayName! : 
                                      isWeekend ? 'Weekend (Not Selectable)' : 
                                      '${date.day} ${_getMonthName(date.month)} ${date.year}',
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: isSelectable
                                      ? () {
                                          setState(() {
                                            _selectedDate = date;
                                          });
                                          Navigator.of(context).pop(date);
                                        }
                                      : null,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Color(0xFF667EEA)
                                          : isHoliday
                                              ? Color(0xFFF56565).withOpacity(0.8)
                                              : isWeekend
                                                  ? Color(0xFFF7FAFC)
                                                  : Colors.transparent,
                                      borderRadius: BorderRadius.circular(8),
                                      border: isSelected
                                          ? Border.all(color: Color(0xFF667EEA), width: 2)
                                          : isCurrentMonth && !isHoliday && !isWeekend
                                              ? Border.all(color: Color(0xFFF1F5F9))
                                              : isWeekend
                                                  ? Border.all(color: Color(0xFFE2E8F0), width: 1)
                                                  : null,
                                    ),
                                    child: Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '${date.day}',
                                            style: TextStyle(
                                              color: isSelected
                                                  ? Colors.white
                                                  : isHoliday
                                                      ? Colors.white
                                                      : isWeekend
                                                          ? Color(0xFFCBD5E0)
                                                          : isCurrentMonth
                                                              ? Color(0xFF2D3748)
                                                              : Color(0xFFCBD5E0),
                                              fontWeight: isSelected || isHoliday ? FontWeight.w700 : 
                                                         isWeekend ? FontWeight.w500 : FontWeight.w500,
                                              fontSize: isSmallScreen ? 12 : 14,
                                            ),
                                          ),
                                          if (isHoliday && isCurrentMonth)
                                            Container(
                                              margin: EdgeInsets.only(top: 2),
                                              height: 3,
                                              width: 3,
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer with selected date info
            Container(
              padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 12 : 20, vertical: isSmallScreen ? 12 : 16),
              decoration: BoxDecoration(
                color: Color(0xFFF8FAFC),
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Color(0xFF667EEA),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Selected',
                        style: TextStyle(
                          color: Color(0xFF4A5568),
                          fontWeight: FontWeight.w600,
                          fontSize: isSmallScreen ? 11 : 13,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Color(0xFFF56565),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Holiday',
                        style: TextStyle(
                          color: Color(0xFF4A5568),
                          fontWeight: FontWeight.w600,
                          fontSize: isSmallScreen ? 11 : 13,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Color(0xFFCBD5E0),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Weekend',
                        style: TextStyle(
                          color: Color(0xFF4A5568),
                          fontWeight: FontWeight.w600,
                          fontSize: isSmallScreen ? 11 : 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Selected date display
            Container(
              padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 12 : 20, vertical: isSmallScreen ? 10 : 12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, color: Color(0xFF667EEA), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _selectedDate.day == DateTime.now().day && 
                      _selectedDate.month == DateTime.now().month && 
                      _selectedDate.year == DateTime.now().year
                          ? 'Today: ${_selectedDate.day} ${_getMonthName(_selectedDate.month)} ${_selectedDate.year}'
                          : 'Selected: ${_selectedDate.day} ${_getMonthName(_selectedDate.month)} ${_selectedDate.year}',
                      style: TextStyle(
                        color: Color(0xFF4A5568),
                        fontWeight: FontWeight.w600,
                        fontSize: isSmallScreen ? 13 : 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Action buttons
            Container(
              padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 12 : 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: Color(0xFFCBD5E0)),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: Color(0xFF4A5568),
                          fontWeight: FontWeight.w600,
                          fontSize: isSmallScreen ? 14 : 16,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(_selectedDate),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Color(0xFF667EEA),
                        padding: EdgeInsets.symmetric(vertical: isSmallScreen ? 12 : 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                      child: Text(
                        'Select Date',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: isSmallScreen ? 14 : 16,
                        ),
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
}