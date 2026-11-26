import 'package:flutter/material.dart';
import '../grade.dart';
import '../grade_detail.dart';
import '../../core/widgets/circular_progress_bar.dart';

class GradeCircle extends StatefulWidget {
  final Grade grade;
  final Grade? previousGrade;
  final double size;
  final double fontSize;
  final int animationMs;
  final VoidCallback? onTap;
  final bool showDetailOnTap;
  final bool animate;

  const GradeCircle({
    super.key,
    required this.grade,
    this.previousGrade,
    this.size = 100,
    this.fontSize = 20,
    required this.animationMs,
    this.onTap,
    this.showDetailOnTap = false,
    this.animate = true,
  });

  @override
  State<GradeCircle> createState() => _GradeCircleState();
}

class _GradeCircleState extends State<GradeCircle>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _animation;

  bool get _shouldAnimate => widget.animate && widget.animationMs > 0;

  @override
  void initState() {
    super.initState();
    if (_shouldAnimate) {
      _initAnimation(begin: 0, end: widget.grade.value);
      // Wait for the page transition to finish before starting
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          _controller?.forward();
        }
      });
    }
  }

  void _initAnimation({required double begin, required double end}) {
    _controller ??= AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.animationMs),
    );
    _animation = Tween<double>(
      begin: begin,
      end: end,
    ).animate(CurvedAnimation(parent: _controller!, curve: Curves.easeOutCubic));
  }

  @override
  void didUpdateWidget(covariant GradeCircle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_shouldAnimate && oldWidget.grade.value != widget.grade.value) {
      _initAnimation(begin: oldWidget.grade.value, end: widget.grade.value);
      _controller?.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Color _getGradeColor(double value) {
    if (value <= 0) return Colors.grey;
    if (value >= 6) return Colors.green;
    if (value >= 5) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final label = Center(
      child: Text(
        widget.grade.value <= 0 ? "-" : widget.grade.displayValue,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: widget.fontSize,
          fontWeight: FontWeight.bold,
          color: widget.grade.value <= 0 ? Colors.grey : null,
        ),
      ),
    );
    final gradeColor = _getGradeColor(widget.grade.value);

    return GestureDetector(
      onTap: widget.onTap ??
          (widget.showDetailOnTap
              ? () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => GradeDetail(
                        grade: widget.grade,
                        previousGrade: widget.previousGrade,
                        animationMs: widget.animationMs,
                      ),
                    ),
                  );
                }
              : null),
      child: RepaintBoundary(
        child: _animation != null
            ? AnimatedBuilder(
                animation: _animation!,
                child: label,
                builder: (context, child) {
                  return CircularProgressBar(
                    currentValue: _animation!.value,
                    maxValue: 10,
                    size: widget.size,
                    strokeWidth: widget.size / 10,
                    color: gradeColor,
                    child: child,
                  );
                },
              )
            : CircularProgressBar(
                currentValue: widget.grade.value,
                maxValue: 10,
                size: widget.size,
                strokeWidth: widget.size / 10,
                color: gradeColor,
                child: label,
              ),
      ),
    );
  }
}
