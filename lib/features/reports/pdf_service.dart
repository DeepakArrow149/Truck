import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/formatters.dart';
import '../../shared/models/commission_rule.dart';
import '../../shared/models/expense.dart';
import '../../shared/models/fuel_entry.dart';
import '../../shared/models/trip.dart';
import '../../shared/models/trip_pnl.dart';

class PdfService {
  const PdfService();

  /// Generates a formatted per-trip PDF and returns the file path inside
  /// the app documents directory. The file name is stable for a given trip
  /// so repeated exports overwrite.
  Future<File> buildTripSheet({
    required Trip trip,
    required TripPnl pnl,
    required List<FuelEntry> fuel,
    required List<Expense> expenses,
  }) async {
    final pw.Document doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context ctx) => <pw.Widget>[
          _header(trip),
          pw.SizedBox(height: 16),
          _section('Trip summary'),
          _tripSummaryTable(trip),
          pw.SizedBox(height: 16),
          _section('P&L'),
          _pnlTable(pnl),
          pw.SizedBox(height: 16),
          if (fuel.isNotEmpty) ...<pw.Widget>[
            _section('Fuel entries (${fuel.length})'),
            _fuelTable(fuel),
            pw.SizedBox(height: 16),
          ],
          if (expenses.isNotEmpty) ...<pw.Widget>[
            _section('Expenses (${expenses.length})'),
            _expenseTable(expenses),
          ],
        ],
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.centerRight,
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'Generated ${Formatters.dateTime(DateTime.now())}  ·  Page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey600,
            ),
          ),
        ),
      ),
    );

    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory pdfsDir = Directory(p.join(docs.path, 'trip_sheets'));
    if (!pdfsDir.existsSync()) {
      pdfsDir.createSync(recursive: true);
    }
    final String fileName =
        'trip-${trip.id.substring(0, 8)}-${Formatters.date(trip.bookingDate).replaceAll(' ', '_')}.pdf';
    final File file = File(p.join(pdfsDir.path, fileName));
    await file.writeAsBytes(await doc.save());
    return file;
  }

  pw.Widget _header(Trip trip) => pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: <pw.Widget>[
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: <pw.Widget>[
              pw.Text(
                'TRIP SHEET',
                style: pw.TextStyle(
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                trip.providerName,
                style: const pw.TextStyle(fontSize: 13),
              ),
              if (trip.providerPhone != null)
                pw.Text(
                  trip.providerPhone!,
                  style: const pw.TextStyle(
                    fontSize: 11,
                    color: PdfColors.grey700,
                  ),
                ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: <pw.Widget>[
              pw.Text(
                'Booking date',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
              pw.Text(
                Formatters.date(trip.bookingDate),
                style: const pw.TextStyle(fontSize: 12),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                'Status: ${trip.status.name.toUpperCase()}',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ],
      );

  pw.Widget _section(String label) => pw.Container(
        margin: const pw.EdgeInsets.only(bottom: 6),
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        color: PdfColors.blue50,
        child: pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 12,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue900,
          ),
        ),
      );

  pw.Widget _tripSummaryTable(Trip trip) {
    final rows = <List<String>>[
      <String>['Booking amount', Formatters.currency(trip.bookingAmount)],
      <String>[
        'Advance received',
        Formatters.currency(trip.advanceReceived),
      ],
      <String>[
        'Balance received',
        Formatters.currency(trip.balanceReceived),
      ],
      if (trip.materialType != null)
        <String>['Material', trip.materialType!],
      if (trip.weightTons != null)
        <String>['Weight', '${Formatters.number(trip.weightTons!)} tons'],
      if (trip.pickupAddress != null && trip.pickupAddress!.isNotEmpty)
        <String>['Pickup', trip.pickupAddress!],
      if (trip.startOdometer != null)
        <String>[
          'Start odometer',
          '${Formatters.integer(trip.startOdometer!)} km',
        ],
      if (trip.endOdometer != null)
        <String>[
          'End odometer',
          '${Formatters.integer(trip.endOdometer!)} km',
        ],
      if (trip.distanceKm != null)
        <String>[
          'Distance',
          '${Formatters.integer(trip.distanceKm!)} km',
        ],
      <String>['Commission rule', _ruleLabel(trip.commissionRule)],
    ];
    return _twoColTable(rows);
  }

  pw.Widget _pnlTable(TripPnl pnl) {
    final List<List<String>> rows = <List<String>>[
      <String>['Booking amount', Formatters.currency(pnl.bookingAmount)],
      <String>['Fuel total', '- ${Formatters.currency(pnl.fuelTotal)}'],
      <String>['Expenses total', '- ${Formatters.currency(pnl.expenseTotal)}'],
      <String>['Commission', '- ${Formatters.currency(pnl.commission)}'],
    ];
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: <pw.Widget>[
        _twoColTable(rows),
        pw.Container(
          margin: const pw.EdgeInsets.only(top: 8),
          padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 8),
          decoration: pw.BoxDecoration(
            color: pnl.netProfit >= 0 ? PdfColors.green50 : PdfColors.red50,
            border: pw.Border.all(
              color: pnl.netProfit >= 0
                  ? PdfColors.green400
                  : PdfColors.red400,
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: <pw.Widget>[
              pw.Text(
                'Net profit',
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                Formatters.currency(pnl.netProfit),
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: pnl.netProfit >= 0
                      ? PdfColors.green900
                      : PdfColors.red900,
                ),
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: <pw.Widget>[
            pw.Text(
              'Outstanding balance',
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.Text(
              Formatters.currency(pnl.receivableBalance),
              style: const pw.TextStyle(fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }

  pw.Widget _fuelTable(List<FuelEntry> items) {
    final headers = <String>[
      'Date',
      'Type',
      'Qty',
      'Rate',
      'Amount',
      'Station',
    ];
    final data = items
        .map(
          (f) => <String>[
            Formatters.date(f.createdAt),
            f.fuelType.name,
            '${Formatters.number(f.quantity)} ${f.fuelType.unit}',
            Formatters.currency(f.rate),
            Formatters.currency(f.amount),
            f.stationName ?? '-',
          ],
        )
        .toList();
    return _dataTable(headers, data, numericColumns: const <int>{3, 4});
  }

  pw.Widget _expenseTable(List<Expense> items) {
    final headers = <String>['Date', 'Category', 'Amount', 'Notes'];
    final data = items
        .map(
          (e) => <String>[
            Formatters.date(e.createdAt),
            e.category,
            Formatters.currency(e.amount),
            e.notes ?? '',
          ],
        )
        .toList();
    return _dataTable(headers, data, numericColumns: const <int>{2});
  }

  pw.Widget _twoColTable(List<List<String>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(2),
        1: pw.FlexColumnWidth(3),
      },
      children: rows
          .map(
            (r) => pw.TableRow(
              children: <pw.Widget>[
                pw.Padding(
                  padding:
                      const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                  child: pw.Text(
                    r[0],
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                ),
                pw.Padding(
                  padding:
                      const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 6),
                  child: pw.Text(
                    r[1],
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ),
              ],
            ),
          )
          .toList(),
    );
  }

  pw.Widget _dataTable(
    List<String> headers,
    List<List<String>> rows, {
    Set<int> numericColumns = const <int>{},
  }) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: const <int, pw.TableColumnWidth>{
        0: pw.FlexColumnWidth(1.2),
      },
      children: <pw.TableRow>[
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey100),
          children: <pw.Widget>[
            for (int i = 0; i < headers.length; i++)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                    vertical: 4, horizontal: 6),
                child: pw.Text(
                  headers[i],
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: numericColumns.contains(i)
                      ? pw.TextAlign.right
                      : pw.TextAlign.left,
                ),
              ),
          ],
        ),
        for (final row in rows)
          pw.TableRow(
            children: <pw.Widget>[
              for (int i = 0; i < row.length; i++)
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                      vertical: 4, horizontal: 6),
                  child: pw.Text(
                    row[i],
                    style: const pw.TextStyle(fontSize: 9),
                    textAlign: numericColumns.contains(i)
                        ? pw.TextAlign.right
                        : pw.TextAlign.left,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  String _ruleLabel(CommissionRule rule) {
    switch (rule.type) {
      case CommissionType.fixed:
        return 'Fixed ${Formatters.currency(rule.value)}';
      case CommissionType.percentOfBooking:
        return '${rule.value.toStringAsFixed(1)}% of booking';
      case CommissionType.perKm:
        return '${Formatters.currency(rule.value)} / km';
      case CommissionType.percentOfProfit:
        return '${rule.value.toStringAsFixed(1)}% of profit';
    }
  }
}
