import 'dart:convert';
import 'dart:typed_data';
import 'refining_chain.dart';

const reportProducts = [
  'planks',
  'metal bars',
  'cloth',
  'leather',
  'stone blocks'
];
const reportRawNames = ['wood', 'ore', 'fiber', 'hide', 'stone'];

String reportNumber(num value, {int decimals = 1}) {
  final parts = value.toStringAsFixed(decimals).split('.');
  final whole =
      parts.first.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  return parts.length == 1 ? whole : '$whole.${parts.last}';
}

String reportSilver(double? value) =>
    value == null ? 'Not recorded' : '${reportNumber(value)} silver';

String reportDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec'
  ];
  final offset = date.timeZoneOffset;
  final zone = date.isUtc
      ? 'UTC'
      : 'UTC${offset.isNegative ? '-' : '+'}${offset.inHours.abs().toString().padLeft(2, '0')}:${(offset.inMinutes.abs() % 60).toString().padLeft(2, '0')}';
  return '${date.day} ${months[date.month - 1]} ${date.year}, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')} $zone';
}

class ReportRow {
  final String label, value;
  const ReportRow(this.label, this.value);
}

class ReportSection {
  final String title;
  final List<ReportRow> rows;
  final String? note;
  const ReportSection(this.title, this.rows, {this.note});
}

class RefiningReport {
  final String title, savedAt, status;
  final List<ReportSection> sections;
  const RefiningReport(this.title, this.savedAt, this.status, this.sections);
  factory RefiningReport.fromChain(RefiningChain source, DateTime date) {
    // Freeze all values at export time; later edits cannot change this history.
    final c = RefiningChain.decode(source.encode());
    final b = ChainCalculator.breakdown(c);
    if (b.steps.isEmpty) {
      throw ArgumentError('Record a refining session before exporting.');
    }
    final product = reportProducts[c.material],
        raw = reportRawNames[c.material];
    final last = b.steps.last;
    final inputLeft = b.allInventoryValue == null
        ? null
        : b.allInventoryValue! -
            b.ledger.inventory.last.quantity * b.ledger.inventory.last.unitCost;
    final estimated = b.steps.any((r) => r.step.stationEstimated == true);
    return RefiningReport(
        '${c.lowerTierName(c.start - 1)} to ${c.outputTierName(c.end)} $product',
        reportDate(date),
        c.complete
            ? 'Refining complete - cost record'
            : 'Partial refining - cost record',
        [
          ReportSection(
              'Materials and spending',
              [
                ReportRow('Starting materials - full value',
                    reportSilver(b.startingMaterialsValue)),
                ReportRow(
                    'Raw materials used', reportSilver(b.rawConsumedValue)),
                ReportRow('Starting $product used',
                    reportSilver(b.steps.first.lowerCost)),
                ReportRow(
                    estimated
                        ? 'Station fees - includes estimates'
                        : 'Station payments',
                    reportSilver(b.stationTotal)),
                if (b.stationTotal != null && b.rawConsumedValue != null)
                  ReportRow(
                      'Other expenses',
                      reportSilver(b.addedTotal -
                          b.rawConsumedValue! -
                          b.stationTotal!)),
                ReportRow('Full starting stock plus fees',
                    reportSilver(b.totalInvestment)),
              ],
              note:
                  'Starting stock includes raw materials for recorded tiers only. Carried materials are valued once. Fees marked estimated are not confirmed payments.'),
          ReportSection(
              'Leftover materials after refining',
              [
                for (final r in b.steps)
                  ReportRow(
                      '${c.rawTierName(r.step.tier)} $raw left',
                      r.rawRemaining == null
                          ? 'Not recorded'
                          : '${reportNumber(r.rawRemaining!, decimals: 0)} items / ${reportSilver(r.rawRemainingValue)}'),
                for (final stock
                    in b.ledger.inventory.take(b.ledger.inventory.length - 1))
                  ReportRow('${c.outputTierName(stock.tier)} $product left',
                      '${reportNumber(stock.quantity, decimals: 0)} items / ${reportSilver(stock.quantity * stock.unitCost)}'),
                ReportRow('Leftover inputs - value', reportSilver(inputLeft)),
              ],
              note:
                  'Stock is valued at the entered purchase price or carried production cost. Leftovers are not profit or guaranteed sale proceeds.'),
          ReportSection(
              'Finished materials - cost reference',
              [
                ReportRow(
                    '${c.outputTierName(last.step.tier)} $product produced',
                    reportNumber(last.step.actualOutput!, decimals: 0)),
                ReportRow('Cost per finished item',
                    '${reportNumber(last.outputUnitCost, decimals: 2)} silver'),
                ReportRow('Total cost of finished materials',
                    reportSilver(last.outputCost)),
              ],
              note:
                  'Keep this production cost for your sale reference. When the batch sells, compare the money received after all sale fees with this cost. Leftover input materials are separate and are not part of the finished batch cost.'),
          for (final r in b.steps)
            ReportSection(
                '${c.outputTierName(r.step.tier)} refining details',
                [
                  ReportRow('Recipe per cycle',
                      '${r.outputPerCraft} ${c.outputTierName(r.step.tier)} from ${r.step.rawPerCraft} ${c.rawTierName(r.step.tier)} raw and ${r.lowerPerCraft} ${c.lowerTierName(r.step.tier - 1)} refined'),
                  ReportRow('Finished $product made',
                      reportNumber(r.step.actualOutput!, decimals: 0)),
                  ReportRow('Started with ${c.rawTierName(r.step.tier)} $raw',
                      reportNumber(r.step.rawAvailable, decimals: 0)),
                  ReportRow(
                      '$raw used',
                      r.step.actualRaw == null
                          ? 'Not recorded'
                          : '${reportNumber(r.step.actualRaw!, decimals: 0)} x ${reportNumber(r.step.rawPrice, decimals: 2)} = ${reportSilver(r.rawCost)}'),
                  ReportRow(
                      '$raw returned over all passes',
                      r.rawReturned == null
                          ? 'Not recorded'
                          : reportNumber(r.rawReturned!, decimals: 0)),
                  ReportRow(
                      '$raw actual return rate',
                      r.rawReturnRate == null
                          ? 'Not recorded'
                          : '${reportNumber(r.rawReturnRate!, decimals: 2)}%'),
                  ReportRow(
                      'Started with ${c.lowerTierName(r.step.tier - 1)} $product',
                      reportNumber(r.lowerStarting, decimals: 0)),
                  ReportRow('${c.lowerTierName(r.step.tier - 1)} $product used',
                      '${reportNumber(r.step.actualLower!, decimals: 0)} x ${reportNumber(r.lowerUnitCost, decimals: 2)} = ${reportSilver(r.lowerCost)}'),
                  ReportRow(
                      '$product returned over all passes',
                      r.lowerReturned == null
                          ? 'Not recorded'
                          : reportNumber(r.lowerReturned!, decimals: 0)),
                  ReportRow(
                      '$product actual return rate',
                      r.lowerReturnRate == null
                          ? 'Not recorded'
                          : '${reportNumber(r.lowerReturnRate!, decimals: 2)}%'),
                  ReportRow('Entered expected return rate',
                      '${reportNumber(r.step.returnRate, decimals: 2)}%'),
                  ReportRow(
                      '$raw left after this step',
                      r.rawRemaining == null
                          ? 'Not recorded'
                          : '${reportNumber(r.rawRemaining!, decimals: 0)} / ${reportSilver(r.rawRemainingValue)}'),
                  ReportRow(
                      '${c.lowerTierName(r.step.tier - 1)} $product left after step',
                      '${reportNumber(r.lowerRemaining, decimals: 0)} / ${reportSilver(r.lowerRemainingValue)}'),
                  ReportRow(
                      r.step.stationEstimated == true
                          ? 'Station fee - estimated'
                          : 'Station payment',
                      reportSilver(r.step.actualStation)),
                  if (r.extraCost != null)
                    ReportRow('Other expenses', reportSilver(r.extraCost)),
                  ReportRow('Cost of output made', reportSilver(r.outputCost)),
                ],
                note:
                    'All reuse passes combined. Return rate = (gross recipe usage - net items used) / gross recipe usage. Returned items can be reused again, so total returns differ from final leftovers. Later tiers may consume this output.'),
        ]);
  }
}

/// Small offline PDF writer using built-in Helvetica fonts; no network/fonts.
/// All text is ASCII for consistent rendering with the PDF base fonts.
class RefiningPdf {
  static String ascii(String value) => value
      .replaceAll('×', 'x')
      .replaceAll('·', '-')
      .replaceAll('÷', '/')
      .replaceAll('—', '-')
      .replaceAll('’', "'")
      .replaceAll(RegExp(r'[^\x20-\x7e]'), '?');
  static String escape(String value) => ascii(value)
      .replaceAll('\\', '\\\\')
      .replaceAll('(', '\\(')
      .replaceAll(')', '\\)');
  static List<String> wrap(String value, int limit) {
    final lines = <String>[];
    var line = '';
    for (var word in ascii(value).split(RegExp(r'\s+'))) {
      while (word.length > limit) {
        if (line.isNotEmpty) {
          lines.add(line);
          line = '';
        }
        lines.add(word.substring(0, limit));
        word = word.substring(limit);
      }
      if (line.isNotEmpty && line.length + word.length + 1 > limit) {
        lines.add(line);
        line = '';
      }
      line = line.isEmpty ? word : '$line $word';
    }
    if (line.isNotEmpty) lines.add(line);
    return lines.isEmpty ? [''] : lines;
  }

  static Uint8List build(RefiningReport report) {
    final pages = <StringBuffer>[];
    var y = 0.0;
    void text(String value, double x, double atY,
        {double size = 10,
        bool bold = false,
        String color = '0.17 0.14 0.12'}) {
      pages.last.writeln(
          'BT /${bold ? 'F2' : 'F1'} $size Tf $color rg 1 0 0 1 $x $atY Tm (${escape(value)}) Tj ET');
    }

    void page() {
      pages.add(StringBuffer());
      pages.last.writeln('0.29 0.10 0.09 rg 0 758 595 84 re f');
      text('ALBION REFINER', 40, 808,
          size: 10, bold: true, color: '0.90 0.78 0.55');
      text('Refining breakdown', 40, 780,
          size: 22, bold: true, color: '1 0.97 0.90');
      text(report.title, 40, 735, size: 14, bold: true);
      text('Saved ${report.savedAt}', 40, 716, size: 9);
      text('Status: ${report.status}', 40, 700, size: 9);
      y = 674;
    }

    void need(double height) {
      if (y - height < 54) page();
    }

    page();
    for (final section in report.sections) {
      final sectionHeight = 49.0 +
          section.rows.fold<double>(0, (total, row) {
            final left = wrap(row.label, 42).length,
                right = wrap(row.value, 35).length;
            return total + (left > right ? left : right) * 14 + 8;
          }) +
          (section.note == null ? 0 : wrap(section.note!, 96).length * 12 + 15);
      need(sectionHeight < 610 ? sectionHeight : 86);
      pages.last.writeln('0.94 0.90 0.82 rg 40 ${y - 5} 515 26 re f');
      text(section.title, 49, y + 3, size: 12, bold: true);
      y -= 27;
      for (final row in section.rows) {
        final left = wrap(row.label, 42), right = wrap(row.value, 35);
        final count = left.length > right.length ? left.length : right.length;
        final height = count * 14.0 + 8;
        need(height);
        for (var i = 0; i < left.length; i++) {
          text(left[i], 47, y - i * 14, size: 10);
        }
        for (var i = 0; i < right.length; i++) {
          text(right[i], 310, y - i * 14, size: 10, bold: true);
        }
        y -= height;
        pages.last.writeln(
            '0.86 0.83 0.77 RG 0.4 w 40 ${y + 12} m 555 ${y + 12} l S');
      }
      if (section.note != null) {
        final lines = wrap(section.note!, 96);
        need(lines.length * 12.0 + 12);
        y -= 3;
        for (final line in lines) {
          text(line, 43, y, size: 9, color: '0.38 0.33 0.27');
          y -= 12;
        }
      }
      y -= 22;
    }
    for (var i = 0; i < pages.length; i++) {
      pages[i].writeln(
          'BT /F1 9 Tf 0.4 0.35 0.3 rg 1 0 0 1 40 28 Tm (Saved snapshot - amounts in silver) Tj ET');
      pages[i].writeln(
          'BT /F1 9 Tf 0.4 0.35 0.3 rg 1 0 0 1 480 28 Tm (Page ${i + 1} of ${pages.length}) Tj ET');
    }
    final objects = <String>[
      '<< /Type /Catalog /Pages 2 0 R >>',
      '',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold >>'
    ];
    final kids = <String>[];
    for (final content in pages) {
      final pageId = objects.length + 1, streamId = pageId + 1;
      kids.add('$pageId 0 R');
      objects.add(
          '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R /F2 4 0 R >> >> /Contents $streamId 0 R >>');
      final stream = content.toString();
      objects.add(
          '<< /Length ${asciiEncode(stream).length} >>\nstream\n${stream}endstream');
    }
    objects[1] =
        '<< /Type /Pages /Count ${pages.length} /Kids [${kids.join(' ')}] >>';
    final result = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (var i = 0; i < objects.length; i++) {
      offsets.add(result.length);
      result.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
    }
    final xref = result.length;
    result.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
    for (final offset in offsets.skip(1)) {
      result.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    result.write(
        'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
    return Uint8List.fromList(asciiEncode(result.toString()));
  }

  static List<int> asciiEncode(String value) =>
      const AsciiEncoder().convert(value);
}
