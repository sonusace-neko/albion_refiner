// Pure Dart checks: no Flutter test server or network socket is needed.
import 'dart:convert';
import 'dart:io';
import 'package:albion_refiner/logic/refining_chain.dart';

void close(double actual, double expected, String label) {
  if (!actual.isFinite || (actual - expected).abs() > 0.000001) {
    throw StateError('$label: expected $expected, got $actual');
  }
}

void rejects(void Function() action, String label) {
  try {
    action();
  } on ArgumentError {
    return;
  }
  throw StateError('$label should reject invalid input');
}

void record(ChainStep step, double output, double lower, double added) {
  step.actualOutput = output;
  step.actualLower = lower;
  step.actualAddedCost = added;
}

void main() {
  final c = RefiningChain()
    ..start = 3
    ..startingQuantity = 20
    ..startingPrice = 10;
  for (final s in c.steps) {
    s.rawPrice = 20;
    s.returnRate = 50;
    s.rawAvailable = 1000;
  }
  final plan = ChainCalculator.plan(c);
  close(plan[0].output, 40, 'Starting inventory limits T3 output');
  close(plan[1].output, 80, 'T3 feeds T4');
  close(plan[2].output, 160, 'T4 feeds T5');
  close(plan[2].unitCost * 160, 20 * 10 + 40 * 20 + 80 * 20 + 240 * 20,
      'Starting ingredient and raw materials counted once');
  c.target = 500;
  close(ChainCalculator.plan(c).last.output, 160,
      'Optional target never changes stock-based output');
  c.tiers[3]!.rawAvailable = 10;
  close(ChainCalculator.plan(c).first.output, 10, 'Raw stock limits output');
  c.tiers[3]!.rawAvailable = 0;
  close(ChainCalculator.plan(c).last.output, 0,
      'No raw stock means no downstream production');
  c.tiers[3]!.rawAvailable = 1;
  close(ChainCalculator.plan(c).first.output, 0,
      'Cannot start without one full recipe');
  c.tiers[3]!.rawAvailable = 1000;
  c.tiers[4]!.stationRate = 100;
  rejects(() => ChainCalculator.plan(c), 'Paid station without nutrition');
  c.tiers[4]!.nutrition = 2;
  close(ChainCalculator.plan(c)[1].station, 160, 'Per-tier station charge');
  c.tiers[4]!.stationRate = 0;

  final s = ChainStep(3)
    ..rawPrice = 136
    ..stationRate = 312
    ..nutrition = 3;
  close(ChainCalculator.addedCost(s, 100, 80), 13600 + 80 * 3 * 312 / 100,
      'Added cost uses existing unit price, output, nutrition and station rate');
  close(
      ChainCalculator.addedCost(s, 100, 80, stationOverride: 50, extra: 10),
      13660,
      'Actual station charge replaces estimate and extras are counted once');
  s.nutrition = 0;
  rejects(() => ChainCalculator.addedCost(s, 100, 80),
      'Missing nutrition needs charge override');
  close(ChainCalculator.addedCost(s, 100, 80, stationOverride: 0), 13600,
      'Explicit free charge override');
  rejects(() => ChainCalculator.addedCost(s, 1.5, 80, stationOverride: 0),
      'Actual material quantities must be whole');

  record(c.tiers[3]!, 30, 15, 600);
  record(c.tiers[4]!, 50, 25, 1000);
  record(c.tiers[5]!, 100, 50, 3000);
  final ledger = ChainCalculator.ledger(c);
  close(ledger.invested, 4800, 'Starting stock valued once plus new costs');
  close(ledger.inventory.first.quantity, 5, 'Unused initial T2 retained');
  close(ledger.inventory[1].quantity, 5, 'Unused T3 retained');
  close(ledger.inventory.last.unitCost, 46.25, 'Actual costs carried forward');
  close(ChainCalculator.plan(c).last.output, 100,
      'Recorded output replaces estimated output');
  c.soldQuantity = 40;
  c.saleReceived = 2400;
  final partial = ChainCalculator.ledger(c);
  close(partial.realizedProfit, 550, 'Profit only on sold units');
  close(partial.inventory.last.quantity, 60, 'Unsold final inventory');
  close(
      partial.inventory.fold<double>(
              0, (sum, stock) => sum + stock.quantity * stock.unitCost) +
          c.saleReceived -
          partial.invested,
      partial.realizedProfit,
      'Inventory cost conservation');
  c.soldQuantity = 101;
  rejects(() => ChainCalculator.ledger(c), 'Overselling');
  c.soldQuantity = 40;
  c.tiers[4]!.actualLower = 31;
  rejects(() => ChainCalculator.ledger(c),
      'Consuming unavailable carried inventory');
  c.tiers[4]!.actualLower = 25;
  final restored = RefiningChain.decode(c.encode());
  close(ChainCalculator.ledger(restored).realizedProfit, 550,
      'New saved chain round-trip');
  final old = jsonDecode(c.encode()) as Map<String, dynamic>;
  old.remove('version');
  old.remove('startingQuantity');
  final migrated = RefiningChain.decode(jsonEncode(old));
  close(migrated.startingQuantity, 15,
      'Legacy starting stock inferred from first actual consumption');
  close(ChainCalculator.ledger(migrated).invested, 4750,
      'Legacy investment preserved');
  close(ChainCalculator.ledger(migrated).realizedProfit, 550,
      'Legacy sales and profit preserved');
  restored.clearRecords();
  if (restored.hasRecords || restored.soldQuantity != 0) {
    throw StateError('Records not cleared');
  }
  final gap = RefiningChain()..start = 3;
  record(gap.tiers[4]!, 10, 5, 10);
  rejects(() => ChainCalculator.ledger(gap), 'Out-of-order tracking');
  for (var start = 3; start <= 8; start++) {
    for (var end = start; end <= 8; end++) {
      final chain = RefiningChain()
        ..start = start
        ..end = end
        ..startingQuantity = 100;
      for (final step in chain.steps) {
        step.rawAvailable = 100000;
      }
      final rows = ChainCalculator.plan(chain);
      close(rows.first.lower, 100,
          'Starting stock consumed when not raw-limited');
      for (var i = 0; i < rows.length - 1; i++) {
        close(rows[i].output, rows[i + 1].lower,
            'Forward planned inventory conservation');
      }
    }
  }
  // Reconcile the user's real session, including every reuse payment.
  final session = RefiningChain()
    ..end = 4
    ..startingQuantity = 1334
    ..startingPrice = 105;
  final wood = session.tiers[4]!
    ..rawAvailable = 4995
    ..rawPrice = 136;
  ChainCalculator.recordRemaining(session, wood,
      output: 2103,
      rawRemaining: 2334,
      lowerRemaining: 0,
      stationCharge: 11792);
  final actual = ChainCalculator.breakdown(session);
  close(wood.actualRaw!, 2661, 'Consumption from final remaining wood');
  close(wood.actualLower!, 1334, 'Lower-tier consumption from leftovers');
  close(actual.steps.single.rawReturned!, 1545,
      'Raw returned across all reuse passes');
  close(actual.steps.single.lowerReturned!, 769,
      'Lower-tier returns computed separately');
  close(actual.steps.single.rawReturnRate!, 1545 / 4206 * 100,
      'Actual raw return rate');
  close(actual.steps.single.lowerReturnRate!, 769 / 2103 * 100,
      'Actual refined return rate');
  close(
      actual.startingMaterialsValue!, 819390, 'Full starting materials value');
  close(actual.rawConsumedValue!, 361896, 'Consumed wood value');
  close(actual.rawLeftoverValue!, 317424, 'Remaining wood value');
  close(actual.stationTotal!, 11792, 'Sum of recorded station payments');
  close(actual.totalInvestment!, 831182, 'Starting materials plus fees');
  close(actual.steps.single.outputCost, 513758,
      'Actual finished output production cost');
  close(actual.allInventoryValue!, actual.totalInvestment!,
      'Inventory conserves all investment before sale');
  if (actual.realizedRoi != null) {
    throw StateError('Unsold inventory must not have realized ROI');
  }
  session.soldQuantity = 2103;
  session.saleReceived = 705819.375;
  final sold = ChainCalculator.breakdown(session);
  close(sold.ledger.realizedProfit, 192061.375,
      'Actual net profit after all recorded fees');
  close(sold.realizedRoi!, 192061.375 / 513758 * 100,
      'ROI denominator is sold production cost');
  close(sold.allInventoryValue!, 317424,
      'Sold output removed while raw leftovers remain');
  close(
      sold.allInventoryValue! + session.saleReceived - sold.totalInvestment!,
      sold.ledger.realizedProfit,
      'Full starting purchase, leftovers and profit reconcile');
  final resaved = RefiningChain.decode(session.encode());
  close(ChainCalculator.breakdown(resaved).rawLeftoverValue!, 317424,
      'New breakdown survives save');
  if (resaved.tiers[4]!.stationEstimated != false) {
    throw StateError('Exact-fee flag not saved');
  }
  final invalid = RefiningChain()..end = 4;
  invalid.tiers[4]!.rawAvailable = 100;
  rejects(
      () => ChainCalculator.recordRemaining(invalid, invalid.tiers[4]!,
          output: 10, rawRemaining: 101, lowerRemaining: 0),
      'Remaining exceeds starting stock');
  rejects(
      () => ChainCalculator.recordRemaining(invalid, invalid.tiers[4]!,
          output: 10, rawRemaining: 0, lowerRemaining: 990),
      'Impossible recipe consumption rejected');
  rejects(
      () => ChainCalculator.recordRemaining(invalid, invalid.tiers[4]!,
          output: 10, rawRemaining: 99.5, lowerRemaining: 995),
      'Fractional leftovers rejected');
  if (invalid.tiers[4]!.done) {
    throw StateError('Failed validation must not save a record');
  }
  ChainCalculator.recordRemaining(invalid, invalid.tiers[4]!,
      output: 10, rawRemaining: 90, lowerRemaining: 995);
  if (invalid.tiers[4]!.stationEstimated != true) {
    throw StateError('Estimated fees must be marked');
  }
  final unknown = RefiningChain()..end = 4;
  record(unknown.tiers[4]!, 10, 5, 200);
  final legacyBreakdown = ChainCalculator.breakdown(unknown);
  if (legacyBreakdown.rawLeftoverValue != null ||
      legacyBreakdown.steps.single.rawReturnRate != null ||
      legacyBreakdown.totalInvestment != null) {
    throw StateError('Missing legacy quantities must not be guessed');
  }

  final enchanted = RefiningChain()
    ..enchantment = 1
    ..start = 4
    ..end = 5
    ..startingQuantity = 100
    ..startingPrice = 5;
  enchanted.tiers[4]!
    ..rawAvailable = 200
    ..rawPrice = 10
    ..returnRate = 0
    ..stationRate = 100
    ..nutrition = 2;
  enchanted.tiers[5]!
    ..rawAvailable = 300
    ..rawPrice = 15
    ..returnRate = 0;
  final enchantedPlan = ChainCalculator.plan(enchanted);
  close(enchantedPlan[0].output, 100, 'T4.1 output count');
  close(enchantedPlan[0].lower, 100, 'T4.1 uses normal T3 refined input');
  close(enchantedPlan[0].station, 200, 'T4.1 fee counts refine cycles');
  close(enchantedPlan[0].unitCost, 27, 'T4.1 cost includes normal T3 input');
  close(enchantedPlan[1].output, 100, 'T5.1 output count');
  close(enchantedPlan[1].lower, 100, 'T5.1 carries T4.1 refined input');
  if (enchanted.lowerTierName(3) != 'T3' ||
      enchanted.lowerTierName(4) != 'T4.1' ||
      enchanted.outputTierName(4) != 'T4.1') {
    throw StateError('Enchanted tier labels or T4 exception are incorrect');
  }

  for (var level = 1; level <= 3; level++) {
    final multiplier = 1 << level;
    final stone = RefiningChain()
      ..material = 4
      ..enchantment = level
      ..start = 4
      ..end = 4
      ..startingQuantity = 100.0 * multiplier
      ..startingPrice = 0;
    final step = stone.tiers[4]!
      ..rawAvailable = 200
      ..rawPrice = 10
      ..returnRate = 0
      ..stationRate = 100
      ..nutrition = 2;
    final estimate = ChainCalculator.plan(stone).single;
    close(estimate.crafts, 100, 'Stone .$level craft count');
    close(estimate.output, 100.0 * multiplier, 'Stone .$level block output');
    close(estimate.raw, 200, 'Stone .$level raw amount');
    close(estimate.lower, 100.0 * multiplier,
        'Stone .$level lower-tier blocks');
    close(estimate.station, 200, 'Stone .$level station fee per craft');
    ChainCalculator.recordRemaining(stone, step,
        output: 100.0 * multiplier,
        rawRemaining: 0,
        lowerRemaining: 0);
    final stoneBreakdown = ChainCalculator.breakdown(stone).steps.single;
    close(stoneBreakdown.rawGross, 200, 'Stone .$level gross raw usage');
    close(stoneBreakdown.lowerGross, 100.0 * multiplier,
        'Stone .$level gross lower-tier usage');
    close(step.actualStation!, 200, 'Stone .$level recorded station estimate');
    final restoredStone = RefiningChain.decode(stone.encode());
    if (restoredStone.enchantment != level) {
      throw StateError('Stone .$level enchantment did not survive save/load');
    }
  }
  final enchantedStoneInvalid = RefiningChain()
    ..material = 4
    ..enchantment = 1
    ..start = 4
    ..end = 4;
  enchantedStoneInvalid.tiers[4]!.rawAvailable = 20;
  rejects(
      () => ChainCalculator.recordRemaining(enchantedStoneInvalid,
          enchantedStoneInvalid.tiers[4]!,
          output: 3, rawRemaining: 14, lowerRemaining: 6),
      'Stone output must be a whole recipe batch');
  stdout.writeln(
      'Passed: unenchanted and enchanted recipes, stone batch multipliers, returns, station fees, session reconciliation, leftovers, actual records, inventory conservation, save migration, and forward planning.');
}
