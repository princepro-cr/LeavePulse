// providers/leave_application_provider.dart
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:leavepulse/models/leave_request.dart';

class LeaveApplicationProvider with ChangeNotifier {
  String? _selectedLeaveType;
  DateTime? _startDate;
  DateTime? _endDate;
  String _reason = '';
  bool _isSubmitting = false;
  int? _totalDays;
  bool _calculatingDays = false;
  PlatformFile? _selectedFile;
  String _uploadStatus = '';
  bool _fileRequiredError = false;
  String? _employeeGender;
  List<String> _availableLeaveTypes = ['Annual', 'Sick', 'Casual', 'Unpaid', 'Maternity', 'Paternity']; // Default all types

  // Getters
  String? get selectedLeaveType => _selectedLeaveType;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String get reason => _reason;
  bool get isSubmitting => _isSubmitting;
  int? get totalDays => _totalDays;
  bool get calculatingDays => _calculatingDays;
  PlatformFile? get selectedFile => _selectedFile;
  String get uploadStatus => _uploadStatus;
  bool get fileRequiredError => _fileRequiredError;
  List<String> get availableLeaveTypes => _availableLeaveTypes;

  // Set employee gender and update available leave types
  void setEmployeeGender(String gender) {
    _employeeGender = gender.toLowerCase();
    _updateAvailableLeaveTypes();
    notifyListeners();
  }

  // Update available leave types based on gender
  void _updateAvailableLeaveTypes() {
    if (_employeeGender == null) {
      _availableLeaveTypes = ['Annual', 'Sick', 'Casual', 'Unpaid', 'Maternity', 'Paternity'];
      return;
    }

    final allTypes = ['Annual', 'Sick', 'Casual', 'Unpaid', 'Maternity', 'Paternity'];
    
    _availableLeaveTypes = allTypes.where((type) {
      switch (type) {
        case 'Maternity':
          return _employeeGender == 'female';
        case 'Paternity':
          return _employeeGender == 'male';
        default:
          return true; // Annual, Sick, Casual, Unpaid are available for all
      }
    }).toList();

    // If current selection is not in available types, clear it
    if (_selectedLeaveType != null && !_availableLeaveTypes.contains(_selectedLeaveType)) {
      _selectedLeaveType = null;
    }
  }

  // FIXED: Check if form is valid for submission - Annual leave doesn't require file
  bool get isFormValid {
    bool hasRequiredFields = _selectedLeaveType != null &&
        _startDate != null &&
        _endDate != null &&
        _reason.isNotEmpty;
    
    // For Annual leave, file is optional. For other types, file is required.
    if (_selectedLeaveType == 'Annual') {
      return hasRequiredFields;
    } else {
      return hasRequiredFields && _selectedFile != null;
    }
  }

  // Check if dates are valid (end date not before start date)
  bool get areDatesValid {
    if (_startDate == null || _endDate == null) return true;
    return !_endDate!.isBefore(_startDate!);
  }

  // Setters with notifyListeners()
  void setSelectedLeaveType(String? value) {
    if (value != null && !_availableLeaveTypes.contains(value)) {
      return; // Prevent selecting disallowed leave types
    }
    _selectedLeaveType = value;
    notifyListeners();
  }

  void setStartDate(DateTime? value) {
    _startDate = value;
    if (_startDate != null && _endDate != null && _endDate!.isBefore(_startDate!)) {
      _endDate = null;
      _totalDays = null;
    }
    notifyListeners();
  }

  void setEndDate(DateTime? value) {
    _endDate = value;
    notifyListeners();
  }

  void setReason(String value) {
    _reason = value;
    // Don't notify for every keystroke in reason field
  }

  void setIsSubmitting(bool value) {
    _isSubmitting = value;
    notifyListeners();
  }

  void setTotalDays(int? value) {
    _totalDays = value;
    notifyListeners();
  }

  void setCalculatingDays(bool value) {
    _calculatingDays = value;
    notifyListeners();
  }

  void setSelectedFile(PlatformFile? value) {
    _selectedFile = value;
    _fileRequiredError = false;
    notifyListeners();
  }

  void setUploadStatus(String value) {
    _uploadStatus = value;
    notifyListeners();
  }

  void setFileRequiredError(bool value) {
    _fileRequiredError = value;
    notifyListeners();
  }

  // Calculate working days (same method as in LeaveService for consistency)
  int calculateWorkingDays(DateTime start, DateTime end) {
    int days = 0;
    DateTime current = start;

    while (!current.isAfter(end)) {
      if (current.weekday != DateTime.saturday && current.weekday != DateTime.sunday) {
        days++;
      }
      current = current.add(const Duration(days: 1));
    }
    return days;
  }

  // Calculate total days with notification
  Future<void> calculateTotalDays() async {
    if (_startDate == null || _endDate == null) {
      setTotalDays(null);
      return;
    }
    
    if (!areDatesValid) {
      setTotalDays(0);
      return;
    }
    
    setCalculatingDays(true);
    
    // Simulate calculation delay for better UX
    await Future.delayed(const Duration(milliseconds: 100));
    
    final days = calculateWorkingDays(_startDate!, _endDate!);
    setTotalDays(days);
    setCalculatingDays(false);
  }

  // Create LeaveRequest from current form data - FIXED: Generate ID properly
  LeaveRequest createLeaveRequest({required String employeeId, required String employeeName, required String department}) {
    if (!isFormValid) {
      throw Exception('Form is not valid for submission');
    }

    // Generate a proper Firestore document ID
    final leaveRequestId = FirebaseFirestore.instance.collection('leave_requests').doc().id;

    return LeaveRequest(
      id: leaveRequestId, // Use the generated ID
      employeeId: employeeId,
      employeeName: employeeName,
      department: department,
      leaveType: _selectedLeaveType!,
      startDate: _startDate!,
      endDate: _endDate!,
      totalDays: _totalDays ?? 0,
      reason: _reason,
      appliedDate: DateTime.now(),
      status: 'pending',
      supervisorApproval: 'pending',
      hodApproval: 'pending',
      // Attachment data will be added during submission
    );
  }

  // Create processing LeaveRequest for fast submission - FIXED: Generate ID properly
  LeaveRequest createProcessingLeaveRequest({required String employeeId, required String employeeName, required String department}) {
    if (!isFormValid) {
      throw Exception('Form is not valid for submission');
    }

    // Generate a proper Firestore document ID
    final leaveRequestId = FirebaseFirestore.instance.collection('leave_requests').doc().id;

    final baseRequest = LeaveRequest(
      id: leaveRequestId, // Use the generated ID
      employeeId: employeeId,
      employeeName: employeeName,
      department: department,
      leaveType: _selectedLeaveType!,
      startDate: _startDate!,
      endDate: _endDate!,
      totalDays: _totalDays ?? 0,
      reason: _reason,
      appliedDate: DateTime.now(),
      status: 'processing',
      supervisorApproval: 'pending',
      hodApproval: 'pending',
    );

    return baseRequest.asProcessing();
  }

  // FIXED: Get form validation errors - Annual leave doesn't require file
  List<String> getFormErrors() {
    final errors = <String>[];
    
    if (_selectedLeaveType == null) {
      errors.add('Please select a leave type');
    }
    if (_startDate == null) {
      errors.add('Please select start date');
    }
    if (_endDate == null) {
      errors.add('Please select end date');
    }
    if (!areDatesValid) {
      errors.add('End date cannot be before start date');
    }
    if (_reason.isEmpty) {
      errors.add('Please enter a reason for leave');
    }
    // FIXED: Only require file for non-Annual leave types
    if (_selectedLeaveType != 'Annual' && _selectedFile == null) {
      errors.add('Please attach a document');
    }
    
    return errors;
  }

  // Get attachment info for submission
  Map<String, dynamic> getAttachmentInfo() {
    if (_selectedFile == null) {
      return {};
    }

    return {
      'name': _selectedFile!.name,
      'size': _selectedFile!.size,
      'extension': _selectedFile!.extension,
    };
  }

  // Update with submission result
  void updateWithSubmissionResult({required bool success, String? message, String? error}) {
    if (success) {
      setUploadStatus(message ?? 'Leave submitted successfully!');
    } else {
      setUploadStatus('Failed: ${error ?? 'Unknown error'}');
    }
    setIsSubmitting(false);
  }

  // Reset form
  void resetForm() {
    _selectedLeaveType = null;
    _startDate = null;
    _endDate = null;
    _reason = '';
    _isSubmitting = false;
    _totalDays = null;
    _calculatingDays = false;
    _selectedFile = null;
    _uploadStatus = '';
    _fileRequiredError = false;
    // Don't reset gender and available types - they're employee-specific
    notifyListeners();
  }

  // Clear only submission state
  void clearSubmissionState() {
    _isSubmitting = false;
    _uploadStatus = '';
    notifyListeners();
  }

  // FIXED: Validate form for submission - Annual leave doesn't require file
  bool validateForm() {
    final errors = getFormErrors();
    
    // Set file required error only for non-Annual leave types
    if (_selectedLeaveType != 'Annual') {
      setFileRequiredError(_selectedFile == null);
    } else {
      setFileRequiredError(false);
    }
    
    return errors.isEmpty;
  }

  // Get form data summary for debugging
  Map<String, dynamic> getFormDataSummary() {
    return {
      'leaveType': _selectedLeaveType,
      'startDate': _startDate?.toIso8601String(),
      'endDate': _endDate?.toIso8601String(),
      'totalDays': _totalDays,
      'reasonLength': _reason.length,
      'hasFile': _selectedFile != null,
      'fileName': _selectedFile?.name,
      'fileSize': _selectedFile?.size,
      'employeeGender': _employeeGender,
      'availableLeaveTypes': _availableLeaveTypes,
      'isSubmitting': _isSubmitting,
      'isFormValid': isFormValid,
    };
  }
}