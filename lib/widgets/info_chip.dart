import 'package:flutter/material.dart';

class InfoChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  final EdgeInsetsGeometry padding;

  const InfoChip({
    super.key,
    required this.label,
    required this.color,
    required this.textColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
