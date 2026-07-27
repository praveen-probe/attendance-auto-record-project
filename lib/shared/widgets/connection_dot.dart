import 'package:flutter/material.dart';

class ConnectionDot extends StatelessWidget {
  final bool isConnected;
  final Color? color;

  const ConnectionDot({
    super.key,
    required this.isConnected,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor = color ?? (isConnected ? Colors.green : Colors.red);
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: dotColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: dotColor.withValues(alpha: 0.5),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }
}
