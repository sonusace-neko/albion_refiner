import 'dart:convert';
import 'dart:io';
import 'package:albion_refiner/logic/refining_chain.dart';
import 'package:albion_refiner/logic/refining_report.dart';

void main() {
  final c = RefiningChain()
    ..end = 4
    ..startingQuantity = 1334
    ..startingPrice = 105
    ..sellPrice = 375;
  final step = c.tiers[4]!
    ..rawAvailable = 4995
    ..rawPrice = 136;
  ChainCalculator.recordRemaining(c, step,
      output: 2103,
      rawRemaining: 2334,
      lowerRemaining: 0,
      stationCharge: 11792);
  final before = RefiningReport.fromChain(c, DateTime.utc(2026, 10, 28, 14, 1));
  if (before.status != 'Refining complete - cost record') {
    throw StateError('PDF must describe refining completion, not sales status');
  }
  final beforeText = before.sections
      .expand((s) => s.rows)
      .map((r) => '${r.label}: ${r.value}')
      .join('\n');
  c.soldQuantity = 2103;
  c.saleReceived = 705819.375;
  c.sellPrice = 999;
  c.saleTax = 4;
  final sold = RefiningReport.fromChain(c, DateTime.utc(2026, 10, 28, 14, 1));
  final text = sold.sections
      .expand((s) => s.rows)
      .map((r) => '${r.label}: ${r.value}')
      .join('\n');
  if (text != beforeText ||
      sold.status != before.status ||
      ascii.decode(RefiningPdf.build(before)) !=
          ascii.decode(RefiningPdf.build(sold))) {
    throw StateError(
        'Sales and listing-price changes must not change the production cost record');
  }
  for (final expected in [
    '819,390.0 silver',
    '513,758.0 silver',
    '317,424.0 silver',
    '36.73%',
    '244.30 silver',
    '2,103'
  ]) {
    if (!text.contains(expected)) {
      throw StateError('Missing cost reference: $expected');
    }
  }
  if (sold.sections.any((section) => section.rows.any((row) =>
      RegExp('sale|ROI|profit|sold', caseSensitive: false)
          .hasMatch(row.label)))) {
    throw StateError(
        'Cost PDF must exclude sales, profit, ROI and sold quantities');
  }
  c.startingPrice = 999;
  if (!text.contains('105.00') || sold.title != 'T3 to T4 planks') {
    throw StateError('Snapshot was not frozen');
  }
  final pdf = RefiningPdf.build(sold);
  final body = ascii.decode(pdf);
  if (!body.startsWith('%PDF-1.4') || !body.endsWith('%%EOF\n')) {
    throw StateError('Invalid PDF structure');
  }
  final xrefOffset =
      int.parse(RegExp(r'startxref\n(\d+)').firstMatch(body)!.group(1)!);
  if (body.substring(xrefOffset, xrefOffset + 4) != 'xref') {
    throw StateError('Cross-reference offset incorrect');
  }
  final offsets = RegExp(r'(\d{10}) 00000 n').allMatches(body);
  var id = 1;
  for (final match in offsets) {
    final offset = int.parse(match.group(1)!);
    if (!body.substring(offset).startsWith('${id++} 0 obj')) {
      throw StateError('Invalid object offset');
    }
  }
  Directory('tmp/pdfs').createSync(recursive: true);
  File('tmp/pdfs/refining-breakdown-sample.pdf').writeAsBytesSync(pdf);
  stdout.writeln(
      'Passed: PDF values, snapshot, cost-only scope, sale-independent contents, unit cost, ASCII encoding, and PDF cross-references. Wrote QA sample.');
}
