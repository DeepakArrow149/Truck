import 'package:flutter/material.dart';

enum ExpirySeverity { ok, dueSoon, expired, unset }

class ExpiryStatus {
  const ExpiryStatus({
    required this.severity,
    required this.daysLeft,
    required this.label,
  });

  final ExpirySeverity severity;
  final int? daysLeft;
  final String label;

  Color get color {
    switch (severity) {
      case ExpirySeverity.ok:
        return Colors.green.shade800;
      case ExpirySeverity.dueSoon:
        return Colors.orange.shade800;
      case ExpirySeverity.expired:
        return Colors.red.shade700;
      case ExpirySeverity.unset:
        return Colors.grey.shade600;
    }
  }

  IconData get icon {
    switch (severity) {
      case ExpirySeverity.ok:
        return Icons.check_circle_outline;
      case ExpirySeverity.dueSoon:
        return Icons.warning_amber_outlined;
      case ExpirySeverity.expired:
        return Icons.error_outline;
      case ExpirySeverity.unset:
        return Icons.help_outline;
    }
  }

  static ExpiryStatus compute(DateTime? expiry, {DateTime? now}) {
    if (expiry == null) {
      return const ExpiryStatus(
        severity: ExpirySeverity.unset,
        daysLeft: null,
        label: 'Not set',
      );
    }
    final DateTime reference = now ?? DateTime.now();
    final DateTime refDay =
        DateTime(reference.year, reference.month, reference.day);
    final DateTime expDay =
        DateTime(expiry.year, expiry.month, expiry.day);
    final int days = expDay.difference(refDay).inDays;
    if (days < 0) {
      return ExpiryStatus(
        severity: ExpirySeverity.expired,
        daysLeft: days,
        label: 'Expired ${-days} day${-days == 1 ? '' : 's'} ago',
      );
    }
    if (days <= 30) {
      return ExpiryStatus(
        severity: ExpirySeverity.dueSoon,
        daysLeft: days,
        label: days == 0
            ? 'Expires today'
            : 'Expires in $days day${days == 1 ? '' : 's'}',
      );
    }
    return ExpiryStatus(
      severity: ExpirySeverity.ok,
      daysLeft: days,
      label: 'Valid — $days days left',
    );
  }
}
