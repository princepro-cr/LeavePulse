import 'package:flutter/material.dart';
import 'package:leavepulse/utils/app_colors.dart';

class SimpleBarChart extends StatefulWidget {
  final Map<String, int> data;
  final bool isInteractive;
  final String? emptyStateMessage;
  final double height;

  const SimpleBarChart({
    super.key, 
    required this.data, 
    this.isInteractive = false,
    this.emptyStateMessage,
    this.height = 180,
  });

  @override
  _SimpleBarChartState createState() => _SimpleBarChartState();
}

class _SimpleBarChartState extends State<SimpleBarChart> 
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;
  String? _hoveredKey;
  int? _hoveredValue;
  Offset? _hoverPosition;
  double _barWidth = 0;
  double _spacing = 0;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    );
    _animationController.forward();
  }

  @override
  void didUpdateWidget(SimpleBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _animationController.reset();
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return _buildEmptyState();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate dimensions once per layout
        _barWidth = (constraints.maxWidth / widget.data.length) * 0.6;
        _spacing = (constraints.maxWidth / widget.data.length) * 0.4;

        return Container(
          height: widget.height,
          child: Stack(
            children: [
              // Chart background and bars
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _BarChartPainter(
                        widget.data,
                        animationValue: _animation.value,
                        hoveredKey: _hoveredKey,
                        hoveredValue: _hoveredValue,
                        barWidth: _barWidth,
                        spacing: _spacing,
                      ),
                      size: Size(constraints.maxWidth, widget.height - 16),
                    );
                  },
                ),
              ),
              
              // Interactive overlay
              if (widget.isInteractive)
                Positioned.fill(
                  child: MouseRegion(
                    onHover: (event) => _handleHover(event.localPosition),
                    onExit: (_) => _clearHover(),
                  ),
                ),
              
              // Tooltip
              if (_hoveredKey != null && widget.isInteractive && _hoverPosition != null)
                _buildTooltip(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.bar_chart, size: 40, color: AppColors.neutral),
          const SizedBox(height: 8),
          Text(
            widget.emptyStateMessage ?? 'No Data Available',
            style: TextStyle(
              color: AppColors.neutral,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTooltip() {
    return Positioned(
      left: _hoverPosition!.dx - 40,
      top: _hoverPosition!.dy - 50,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _hoveredKey!,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$_hoveredValue requests',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleHover(Offset position) {
    final index = _getBarIndexFromPosition(position);
    
    if (index >= 0 && index < widget.data.entries.length) {
      final entry = widget.data.entries.elementAt(index);
      setState(() {
        _hoveredKey = entry.key;
        _hoveredValue = entry.value;
        _hoverPosition = position;
      });
    } else {
      _clearHover();
    }
  }

  void _clearHover() {
    setState(() {
      _hoveredKey = null;
      _hoveredValue = null;
      _hoverPosition = null;
    });
  }

  int _getBarIndexFromPosition(Offset position) {
    final totalBarSpace = _barWidth + _spacing;
    final index = (position.dx / totalBarSpace).floor();
    
    final barStart = index * totalBarSpace + _spacing / 2;
    final barEnd = barStart + _barWidth;
    
    if (position.dx >= barStart && position.dx <= barEnd && 
        index >= 0 && index < widget.data.length) {
      return index;
    }
    return -1;
  }
}

class _BarChartPainter extends CustomPainter {
  final Map<String, int> data;
  final double animationValue;
  final String? hoveredKey;
  final int? hoveredValue;
  final double barWidth;
  final double spacing;

  _BarChartPainter(
    this.data, {
    this.animationValue = 1.0,
    this.hoveredKey,
    this.hoveredValue,
    required this.barWidth,
    required this.spacing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawBaseline(canvas, size);
    _drawBars(canvas, size);
  }

  void _drawBaseline(Canvas canvas, Size size) {
    final paintAxis = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1.5;

    canvas.drawLine(
      Offset(0, size.height - 25),
      Offset(size.width, size.height - 25),
      paintAxis
    );
  }

  void _drawBars(Canvas canvas, Size size) {
    final maxVal = data.values.isEmpty ? 1 : data.values.reduce((a, b) => a > b ? a : b);
    int index = 0;

    for (final entry in data.entries) {
      _drawSingleBar(canvas, size, entry.key, entry.value, maxVal, index);
      index++;
    }
  }

  void _drawSingleBar(Canvas canvas, Size size, String key, int value, int maxVal, int index) {
    final normalized = value / (maxVal == 0 ? 1 : maxVal);
    final animatedHeight = (size.height - 50) * normalized * animationValue;
    final x = spacing / 2 + index * (barWidth + spacing);
    
    final rect = Rect.fromLTWH(
      x,
      size.height - 25 - animatedHeight,
      barWidth,
      animatedHeight
    );
    
    final isHovered = hoveredKey == key;
    final baseColor = _getColorByIndex(index);
    
    _drawBarShadow(canvas, rect, baseColor, isHovered);
    _drawBar(canvas, rect, baseColor);
    
    if (isHovered) {
      _drawHoverEffects(canvas, rect, baseColor);
    }
    
    _drawBarLabel(canvas, size, key, x, isHovered);
    _drawBarValue(canvas, rect, value, x);
  }

  void _drawBarShadow(Canvas canvas, Rect rect, Color color, bool isHovered) {
    if (isHovered) {
      final glowPaint = Paint()
        ..color = color.withOpacity(0.3)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      
      final glowRect = Rect.fromLTWH(
        rect.left - 2,
        rect.top - 2,
        rect.width + 4,
        rect.height + 4
      );
      
      canvas.drawRRect(
        RRect.fromRectAndRadius(glowRect, const Radius.circular(8)),
        glowPaint
      );
    }
  }

  void _drawBar(Canvas canvas, Rect rect, Color baseColor) {
    final paintBar = Paint()..style = PaintingStyle.fill;
    final gradient = LinearGradient(
      colors: [
        baseColor,
        baseColor.withOpacity(0.8),
      ],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ).createShader(rect);
    
    paintBar.shader = gradient;
    
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      paintBar
    );
  }

  void _drawHoverEffects(Canvas canvas, Rect rect, Color baseColor) {
    final paintHover = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = Colors.white;

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(6)),
      paintHover
    );
  }

  void _drawBarLabel(Canvas canvas, Size size, String key, double x, bool isHovered) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: key,
        style: TextStyle(
          fontSize: 9,
          color: AppColors.textSecondary,
          fontWeight: isHovered ? FontWeight.bold : FontWeight.w500,
        )
      ),
      textDirection: TextDirection.ltr
    );
    
    textPainter.layout(maxWidth: barWidth + 6);
    final textX = x + (barWidth - textPainter.width) / 2;
    textPainter.paint(canvas, Offset(textX, size.height - 20));
  }

  void _drawBarValue(Canvas canvas, Rect rect, int value, double x) {
    if (animationValue > 0.3) {
      final textPainter = TextPainter(
        text: TextSpan(
          text: value.toString(),
          style: const TextStyle(
            fontSize: 10,
            color: Colors.white,
            fontWeight: FontWeight.w800,
            shadows: [
              Shadow(
                color: Colors.black45,
                blurRadius: 2,
                offset: Offset(1, 1),
              ),
            ],
          )
        ),
        textDirection: TextDirection.ltr
      );
      
      textPainter.layout();
      final textX = x + (barWidth - textPainter.width) / 2;
      final textY = rect.top - 5;
      
      final textOpacity = (animationValue - 0.3) / 0.7;
      if (textOpacity > 0) {
        canvas.save();
        canvas.translate(textX, textY);
        canvas.scale(textOpacity, textOpacity);
        textPainter.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }
  }

  Color _getColorByIndex(int index) {
    const colors = [
      AppColors.leaveAnnual,
      AppColors.leaveSick,
      AppColors.leaveCasual,
      AppColors.leaveMaternity,
      AppColors.leavePaternity,
      AppColors.leaveUnpaid,
      AppColors.primary,
      AppColors.secondary,
    ];
    return colors[index % colors.length];
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter oldDelegate) {
    return oldDelegate.data != data ||
           oldDelegate.animationValue != animationValue ||
           oldDelegate.hoveredKey != hoveredKey ||
           oldDelegate.hoveredValue != hoveredValue ||
           oldDelegate.barWidth != barWidth ||
           oldDelegate.spacing != spacing;
  }
}

 

// Usage example:
class BarChartExample extends StatelessWidget {
  final Map<String, int> sampleData = {
    'Jan': 45,
    'Feb': 78,
    'Mar': 32,
    'Apr': 91,
    'May': 56,
    'Jun': 67,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bar Chart Demo'),
        backgroundColor: AppColors.primary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SimpleBarChart(
              data: sampleData,
              isInteractive: true,
              height: 200,
              emptyStateMessage: 'No chart data available',
            ),
            const SizedBox(height: 20),
            const Text(
              'Interactive Bar Chart',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}