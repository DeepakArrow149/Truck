import 'package:flutter/material.dart';

import '../models/enums.dart';

class TripStatusChip extends StatelessWidget {
  const TripStatusChip({super.key, required this.status});

  final TripStatus status;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color bg;
    final Color fg;
    switch (status) {
      case TripStatus.created:
        bg = scheme.surfaceContainerHighest;
        fg = scheme.onSurface;
      case TripStatus.loaded:
        bg = Colors.amber.shade100;
        fg = Colors.amber.shade900;
      case TripStatus.inTransit:
        bg = Colors.blue.shade100;
        fg = Colors.blue.shade900;
      case TripStatus.dispatched:
        bg = Colors.teal.shade100;
        fg = Colors.teal.shade900;
      case TripStatus.closed:
        bg = Colors.green.shade100;
        fg = Colors.green.shade900;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
