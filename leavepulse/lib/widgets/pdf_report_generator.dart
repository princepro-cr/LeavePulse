import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:leavepulse/models/employee.dart';
import 'package:leavepulse/models/leave_request.dart';

class PdfReportGenerator {
  static Future<PdfDocument> generateReport({
    required Employee employee,
    required List<LeaveRequest> leaves,
    required DateTimeRange? dateRange,
  }) async {
    final PdfDocument document = PdfDocument();
    final PdfPage page = document.pages.add();
    PdfGraphics graphics = page.graphics;

    // Set up fonts
    final PdfFont headerFont = PdfStandardFont(PdfFontFamily.helvetica, 24, style: PdfFontStyle.bold);
    final PdfFont titleFont = PdfStandardFont(PdfFontFamily.helvetica, 18, style: PdfFontStyle.bold);
    final PdfFont subtitleFont = PdfStandardFont(PdfFontFamily.helvetica, 14, style: PdfFontStyle.bold);
    final PdfFont normalFont = PdfStandardFont(PdfFontFamily.helvetica, 12);
    final PdfFont smallFont = PdfStandardFont(PdfFontFamily.helvetica, 10);
    final PdfFont tableHeaderFont = PdfStandardFont(PdfFontFamily.helvetica, 11, style: PdfFontStyle.bold);
    final PdfFont tableCellFont = PdfStandardFont(PdfFontFamily.helvetica, 10);

    double yPos = 20;

    // Draw header with background
    _drawHeader(graphics, page, headerFont, 'Leave Summary Report', yPos);
    yPos += 50;

    // Report information section
    yPos = _drawReportInfo(graphics, page, employee, dateRange, normalFont, yPos);
    yPos += 20;

    // Summary Statistics
    yPos = _drawSummaryStatistics(graphics, page, leaves, titleFont, tableHeaderFont, tableCellFont, yPos);
    yPos += 20;

    // Visual Charts Section
    yPos = _drawVisualChartsSection(graphics, page, leaves, titleFont, normalFont, yPos);
    yPos += 20;

    // Leave Requests Table
    _drawLeaveRequestsTable(document, graphics, page, leaves, titleFont, tableHeaderFont, tableCellFont, yPos);

    return document;
  }

  static void _drawHeader(PdfGraphics graphics, PdfPage page, PdfFont font, String text, double yPos) {
    // Draw background
    graphics.drawRectangle(
      brush: PdfSolidBrush(PdfColor(33, 150, 243)),
      bounds: Rect.fromLTWH(0, 0, page.size.width, 60)
    );
    
    // Draw text
    graphics.drawString(
      text,
      font,
      brush: PdfSolidBrush(PdfColor(255, 255, 255)),
      bounds: Rect.fromLTWH(0, yPos, page.size.width, 40),
      format: PdfStringFormat(alignment: PdfTextAlignment.center)
    );
  }

  static double _drawReportInfo(PdfGraphics graphics, PdfPage page, Employee employee, DateTimeRange? dateRange, PdfFont font, double yPos) {
    final info = PdfGrid();
    info.columns.add(count: 2);
    info.style.cellPadding = PdfPaddings(left: 5, top: 5, right: 5, bottom: 5);

    // Add rows
    _addInfoRow(info, 'Generated for:', '${employee.firstName} ${employee.lastName}');
    _addInfoRow(info, 'Role:', employee.role);
    if (employee.role == 'supervisor') {
      _addInfoRow(info, 'Department:', employee.department);
    }
    _addInfoRow(info, 'Date Range:', dateRange != null 
      ? '${_formatDate(dateRange.start)} to ${_formatDate(dateRange.end)}' 
      : 'All Time');
    _addInfoRow(info, 'Generated on:', _formatDate(DateTime.now()));

    // Draw grid
    info.draw(
      page: page,
      bounds: Rect.fromLTWH(50, yPos, page.size.width - 100, 0),
    );

    return yPos + (info.rows.count * 25) + 10;
  }

  static void _addInfoRow(PdfGrid grid, String label, String value) {
    final row = grid.rows.add();
    row.cells[0].value = label;
    row.cells[1].value = value;
    row.cells[0].style.font = PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold);
    row.cells[1].style.font = PdfStandardFont(PdfFontFamily.helvetica, 10);
  }

  static double _drawSummaryStatistics(PdfGraphics graphics, PdfPage page, List<LeaveRequest> leaves, PdfFont titleFont, PdfFont tableHeaderFont, PdfFont tableCellFont, double yPos) {
    // Draw title
    graphics.drawString(
      'Summary Statistics',
      titleFont,
      bounds: Rect.fromLTWH(50, yPos, page.size.width - 100, 25),
      format: PdfStringFormat(alignment: PdfTextAlignment.left)
    );
    yPos += 30;

    final total = leaves.length;
    final approved = leaves.where((r) => r.status.toLowerCase() == 'approved').length;
    final pending = leaves.where((r) => r.status.toLowerCase() == 'pending').length;
    final rejected = leaves.where((r) => r.status.toLowerCase() == 'rejected').length;
    final cancelled = leaves.where((r) => r.status.toLowerCase() == 'cancelled').length;

    // Create statistics grid
    final statsGrid = PdfGrid();
    statsGrid.columns.add(count: 2);
    statsGrid.style.cellPadding = PdfPaddings(left: 10, top: 8, right: 10, bottom: 8);

    // Add header
    final headerRow = statsGrid.rows.add();
    headerRow.cells[0].value = 'Status';
    headerRow.cells[1].value = 'Count';
    headerRow.style.backgroundBrush = PdfSolidBrush(PdfColor(240, 240, 240));
    headerRow.style.font = tableHeaderFont;

    // Add data rows
    _addStatRow(statsGrid, 'Total Requests', total, tableCellFont);
    _addStatRow(statsGrid, 'Approved', approved, tableCellFont);
    _addStatRow(statsGrid, 'Pending', pending, tableCellFont);
    _addStatRow(statsGrid, 'Rejected', rejected, tableCellFont);
    if (cancelled > 0) {
      _addStatRow(statsGrid, 'Cancelled', cancelled, tableCellFont);
    }

    // Draw grid
    statsGrid.draw(
      page: page,
      bounds: Rect.fromLTWH(50, yPos, page.size.width - 100, 0),
    );

    return yPos + (statsGrid.rows.count * 30) + 10;
  }

  static void _addStatRow(PdfGrid grid, String label, int count, PdfFont font) {
    final row = grid.rows.add();
    row.cells[0].value = label;
    row.cells[1].value = count.toString();
    row.cells[0].style.font = font;
    row.cells[1].style.font = PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold);
  }

  static double _drawVisualChartsSection(PdfGraphics graphics, PdfPage page, List<LeaveRequest> leaves, PdfFont titleFont, PdfFont normalFont, double yPos) {
    // Draw section title
    graphics.drawString(
      'Visual Analytics',
      titleFont,
      bounds: Rect.fromLTWH(50, yPos, page.size.width - 100, 25),
      format: PdfStringFormat(alignment: PdfTextAlignment.left)
    );
    yPos += 35;

    // Calculate data for charts
    final Map<String, int> typeCounts = {};
    final Map<String, int> statusCounts = {};
    final Map<String, int> monthCounts = {};

    for (var r in leaves) {
      // Leave type counts
      typeCounts[r.leaveType] = (typeCounts[r.leaveType] ?? 0) + 1;
      
      // Status counts
      statusCounts[r.status] = (statusCounts[r.status] ?? 0) + 1;
      
      // Monthly counts
      final monthName = _getMonthName(r.appliedDate.month);
      monthCounts[monthName] = (monthCounts[monthName] ?? 0) + 1;
    }

    // Create a grid layout for charts
    final double chartWidth = (page.size.width - 120) / 2;
    final double chartHeight = 180;

    // Left side: Leave Type Distribution
    _drawLeaveTypeChart(graphics, page, typeCounts, 50, yPos, chartWidth, chartHeight, normalFont);
    
    // Right side: Status Distribution
    _drawStatusChart(graphics, page, statusCounts, 60 + chartWidth, yPos, chartWidth, chartHeight, normalFont);

    yPos += chartHeight + 20;

    // Monthly Trends (full width)
    _drawMonthlyTrendsChart(graphics, page, monthCounts, 50, yPos, page.size.width - 100, 150, normalFont);

    return yPos + 170;
  }

  // Helper: create lighter version of PdfColor to simulate opacity
  static PdfColor _blendWithWhite(PdfColor base, double alpha) {
    int blend(int channel) {
      return ((255 * (1 - alpha)) + (channel * alpha)).round().clamp(0, 255);
    }
    return PdfColor(blend(base.r), blend(base.g), blend(base.b));
  }

  static void _drawLeaveTypeChart(PdfGraphics graphics, PdfPage page, Map<String, int> data, double x, double y, double width, double height, PdfFont font) {
    // Draw chart title
    graphics.drawString(
      'Leave Types',
      PdfStandardFont(PdfFontFamily.helvetica, 12, style: PdfFontStyle.bold),
      bounds: Rect.fromLTWH(x, y, width, 20),
      format: PdfStringFormat(alignment: PdfTextAlignment.center)
    );
    y += 25;

    if (data.isEmpty) {
      graphics.drawString(
        'No data available',
        font,
        bounds: Rect.fromLTWH(x, y, width, height),
        format: PdfStringFormat(alignment: PdfTextAlignment.center)
      );
      return;
    }

    // Draw pie chart representation using colored rectangles
    final double itemHeight = 20.0;
    final double maxValue = data.values.reduce((a, b) => a > b ? a : b).toDouble();
    final double barWidth = width * 0.6;

    double currentY = y;
    data.forEach((type, count) {
      // Draw color indicator
      final color = _getLeaveTypeColor(type);
      graphics.drawRectangle(
        brush: PdfSolidBrush(color),
        bounds: Rect.fromLTWH(x, currentY, 12, 12)
      );

      // Draw label
      graphics.drawString(
        type,
        font,
        bounds: Rect.fromLTWH(x + 18, currentY - 2, width - 100, 16)
      );

      // Draw count
      graphics.drawString(
        count.toString(),
        PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold),
        bounds: Rect.fromLTWH(x + width - 30, currentY - 2, 30, 16),
        format: PdfStringFormat(alignment: PdfTextAlignment.right)
      );

      // Draw bar - FIXED: using _blendWithWhite instead of withOpacity
      final double barLength = (count / maxValue) * barWidth;
      final PdfColor lightColor = _blendWithWhite(color, 0.3);
      
      graphics.drawRectangle(
        brush: PdfSolidBrush(lightColor),
        bounds: Rect.fromLTWH(x + width - barWidth - 40, currentY + 4, barLength, 6)
      );

      currentY += itemHeight;
    });
  }

  static void _drawStatusChart(PdfGraphics graphics, PdfPage page, Map<String, int> data, double x, double y, double width, double height, PdfFont font) {
    // Draw chart title
    graphics.drawString(
      'Status Distribution',
      PdfStandardFont(PdfFontFamily.helvetica, 12, style: PdfFontStyle.bold),
      bounds: Rect.fromLTWH(x, y, width, 20),
      format: PdfStringFormat(alignment: PdfTextAlignment.center)
    );
    y += 25;

    if (data.isEmpty) {
      graphics.drawString(
        'No data available',
        font,
        bounds: Rect.fromLTWH(x, y, width, height),
        format: PdfStringFormat(alignment: PdfTextAlignment.center)
      );
      return;
    }

    // Calculate total for percentages
    final total = data.values.reduce((a, b) => a + b);

    // Draw status indicators with percentages
    final double itemHeight = 25.0;
    double currentY = y;

    // Define status colors
    final statusColors = {
      'approved': PdfColor(76, 175, 80),
      'pending': PdfColor(255, 152, 0),
      'rejected': PdfColor(244, 67, 54),
      'cancelled': PdfColor(158, 158, 158),
    };

    data.forEach((status, count) {
      final percentage = (count / total * 100).toStringAsFixed(1);
      final color = statusColors[status.toLowerCase()] ?? PdfColor(33, 150, 243);

      // Draw color indicator
      graphics.drawRectangle(
        brush: PdfSolidBrush(color),
        bounds: Rect.fromLTWH(x, currentY, 12, 12)
      );

      // Draw status label
      final statusText = '${status[0].toUpperCase()}${status.substring(1)}';
      graphics.drawString(
        statusText,
        font,
        bounds: Rect.fromLTWH(x + 18, currentY - 2, width - 80, 16)
      );

      // Draw percentage and count
      final infoText = '$percentage% ($count)';
      graphics.drawString(
        infoText,
        PdfStandardFont(PdfFontFamily.helvetica, 10, style: PdfFontStyle.bold),
        bounds: Rect.fromLTWH(x + width - 60, currentY - 2, 60, 16),
        format: PdfStringFormat(alignment: PdfTextAlignment.right)
      );

      currentY += itemHeight;
    });
  }

  static void _drawMonthlyTrendsChart(PdfGraphics graphics, PdfPage page, Map<String, int> data, double x, double y, double width, double height, PdfFont font) {
    // Draw chart title
    graphics.drawString(
      'Monthly Trends',
      PdfStandardFont(PdfFontFamily.helvetica, 12, style: PdfFontStyle.bold),
      bounds: Rect.fromLTWH(x, y, width, 20),
      format: PdfStringFormat(alignment: PdfTextAlignment.center)
    );
    y += 25;

    if (data.isEmpty) {
      graphics.drawString(
        'No data available',
        font,
        bounds: Rect.fromLTWH(x, y, width, height),
        format: PdfStringFormat(alignment: PdfTextAlignment.center)
      );
      return;
    }

    // Order months correctly
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final orderedData = <String, int>{};
    for (var month in months) {
      if (data.containsKey(month)) {
        orderedData[month] = data[month]!;
      }
    }

    if (orderedData.isEmpty) return;

    // Calculate max value for scaling
    final maxValue = orderedData.values.reduce((a, b) => a > b ? a : b).toDouble();
    final double barWidth = (width - 100) / orderedData.length;
    final double chartHeight = height - 40;

    double currentX = x + 50;

    // Draw bars for each month
    orderedData.forEach((month, count) {
      final double barHeight = (count / maxValue) * chartHeight;
      
      // Draw bar
      graphics.drawRectangle(
        brush: PdfSolidBrush(PdfColor(33, 150, 243)),
        bounds: Rect.fromLTWH(currentX, y + chartHeight - barHeight, barWidth - 5, barHeight)
      );

      // Draw month label
      graphics.drawString(
        month,
        PdfStandardFont(PdfFontFamily.helvetica, 8),
        bounds: Rect.fromLTWH(currentX, y + chartHeight + 5, barWidth - 5, 12),
        format: PdfStringFormat(alignment: PdfTextAlignment.center)
      );

      // Draw count label
      graphics.drawString(
        count.toString(),
        PdfStandardFont(PdfFontFamily.helvetica, 8, style: PdfFontStyle.bold),
        bounds: Rect.fromLTWH(currentX, y + chartHeight - barHeight - 15, barWidth - 5, 12),
        format: PdfStringFormat(alignment: PdfTextAlignment.center)
      );

      currentX += barWidth;
    });

    // Draw Y-axis labels
    graphics.drawString(
      maxValue.toInt().toString(),
      PdfStandardFont(PdfFontFamily.helvetica, 8),
      bounds: Rect.fromLTWH(x + 10, y - 5, 35, 12),
      format: PdfStringFormat(alignment: PdfTextAlignment.right)
    );
    graphics.drawString(
      '0',
      PdfStandardFont(PdfFontFamily.helvetica, 8),
      bounds: Rect.fromLTWH(x + 10, y + chartHeight - 5, 35, 12),
      format: PdfStringFormat(alignment: PdfTextAlignment.right)
    );
  }

  static void _drawLeaveRequestsTable(PdfDocument document, PdfGraphics graphics, PdfPage page, List<LeaveRequest> leaves, PdfFont titleFont, PdfFont headerFont, PdfFont cellFont, double yPos) {
    // Check if we need a new page for the table
    if (yPos > page.size.height - 200) {
      page = document.pages.add();
      graphics = page.graphics;
      yPos = 20;
    }

    // Draw title
    graphics.drawString(
      'Leave Requests Details',
      titleFont,
      bounds: Rect.fromLTWH(50, yPos, page.size.width - 100, 25),
      format: PdfStringFormat(alignment: PdfTextAlignment.left)
    );
    yPos += 30;

    if (leaves.isEmpty) {
      graphics.drawString(
        'No leave requests available',
        cellFont,
        bounds: Rect.fromLTWH(50, yPos, page.size.width - 100, 20),
        format: PdfStringFormat(alignment: PdfTextAlignment.center)
      );
      return;
    }

    // Create detailed table
    final detailsGrid = PdfGrid();
    detailsGrid.columns.add(count: 7);
    detailsGrid.style.cellPadding = PdfPaddings(left: 5, top: 5, right: 5, bottom: 5);
    detailsGrid.headers.add(1);

    // Add header
    final headerRow = detailsGrid.headers[0];
    headerRow.cells[0].value = 'Employee';
    headerRow.cells[1].value = 'Leave Type';
    headerRow.cells[2].value = 'Start Date';
    headerRow.cells[3].value = 'End Date';
    headerRow.cells[4].value = 'Total Days';
    headerRow.cells[5].value = 'Status';
    headerRow.cells[6].value = 'Applied Date';
    
    // Style header
    for (int i = 0; i < headerRow.cells.count; i++) {
      headerRow.cells[i].style.backgroundBrush = PdfSolidBrush(PdfColor(33, 150, 243));
      headerRow.cells[i].style.textBrush = PdfSolidBrush(PdfColor(255, 255, 255));
      headerRow.cells[i].style.font = headerFont;
    }

    // Add data rows
    for (var leave in leaves.take(50)) {
      final row = detailsGrid.rows.add();
      row.cells[0].value = '${leave.employeeName}';
      row.cells[1].value = leave.leaveType;
      row.cells[2].value = _formatDate(leave.startDate);
      row.cells[3].value = _formatDate(leave.endDate);
      row.cells[4].value = leave.totalDays.toString();
      row.cells[5].value = leave.status;
      row.cells[6].value = _formatDate(leave.appliedDate);

      // Set font for all cells
      for (int i = 0; i < row.cells.count; i++) {
        row.cells[i].style.font = cellFont;
      }

      // Color code status
      final statusCell = row.cells[5];
      switch (leave.status.toLowerCase()) {
        case 'approved':
          statusCell.style.backgroundBrush = PdfSolidBrush(PdfColor(76, 175, 80));
          statusCell.style.textBrush = PdfSolidBrush(PdfColor(255, 255, 255));
          break;
        case 'pending':
          statusCell.style.backgroundBrush = PdfSolidBrush(PdfColor(255, 152, 0));
          statusCell.style.textBrush = PdfSolidBrush(PdfColor(255, 255, 255));
          break;
        case 'rejected':
          statusCell.style.backgroundBrush = PdfSolidBrush(PdfColor(244, 67, 54));
          statusCell.style.textBrush = PdfSolidBrush(PdfColor(255, 255, 255));
          break;
        case 'cancelled':
          statusCell.style.backgroundBrush = PdfSolidBrush(PdfColor(158, 158, 158));
          statusCell.style.textBrush = PdfSolidBrush(PdfColor(255, 255, 255));
          break;
      }
    }

    // Draw grid
    detailsGrid.draw(
      page: page,
      bounds: Rect.fromLTWH(30, yPos, page.size.width - 60, 0),
    );

    // Add page numbers
    _addPageNumbers(document);
  }

  static void _addPageNumbers(PdfDocument document) {
    for (int i = 0; i < document.pages.count; i++) {
      final PdfPage page = document.pages[i];
      final PdfGraphics graphics = page.graphics;
      final PdfFont font = PdfStandardFont(PdfFontFamily.helvetica, 10);
      
      graphics.drawString(
        'Page ${i + 1} of ${document.pages.count}',
        font,
        bounds: Rect.fromLTWH(0, page.size.height - 20, page.size.width - 20, 20),
        format: PdfStringFormat(alignment: PdfTextAlignment.right)
      );
    }
  }

  static String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  static String _getMonthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[month - 1];
  }

  static PdfColor _getLeaveTypeColor(String leaveType) {
    switch (leaveType.toLowerCase()) {
      case 'annual': return PdfColor(33, 150, 243);   // Blue
      case 'sick': return PdfColor(156, 39, 176);     // Purple
      case 'casual': return PdfColor(255, 193, 7);    // Amber
      case 'maternity': return PdfColor(233, 30, 99); // Pink
      case 'paternity': return PdfColor(0, 188, 212); // Cyan
      case 'unpaid': return PdfColor(121, 85, 72);    // Brown
      default: return PdfColor(33, 150, 243);         // Default blue
    }
  }
}