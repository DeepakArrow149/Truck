import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/utils/formatters.dart';
import '../expenses/expense_providers.dart';
import '../fuel/fuel_providers.dart';
import '../trips/trip_providers.dart';
import 'pdf_service.dart';

enum _ExportAction { preview, share }

class TripSheetExport {
  const TripSheetExport._();

  static Future<void> preview(BuildContext context, WidgetRef ref,
          {required String tripId}) =>
      _run(context, ref, tripId: tripId, action: _ExportAction.preview);

  static Future<void> share(BuildContext context, WidgetRef ref,
          {required String tripId}) =>
      _run(context, ref, tripId: tripId, action: _ExportAction.share);

  static Future<void> _run(
    BuildContext context,
    WidgetRef ref, {
    required String tripId,
    required _ExportAction action,
  }) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final pnl = await ref.read(tripPnlProvider(tripId).future);
      final fuel = await ref.read(fuelListProvider(tripId).future);
      final expenses = await ref.read(expenseListProvider(tripId).future);

      final File file = await const PdfService().buildTripSheet(
        trip: pnl.trip,
        pnl: pnl,
        fuel: fuel,
        expenses: expenses,
      );

      switch (action) {
        case _ExportAction.preview:
          await Printing.layoutPdf(onLayout: (_) => file.readAsBytes());
        case _ExportAction.share:
          await Share.shareXFiles(
            <XFile>[XFile(file.path, mimeType: 'application/pdf')],
            subject:
                'Trip sheet - ${pnl.trip.providerName} (${Formatters.date(pnl.trip.bookingDate)})',
            text:
                'Trip sheet for ${pnl.trip.providerName} on ${Formatters.date(pnl.trip.bookingDate)}.',
          );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not generate PDF: $e')),
      );
    }
  }
}
