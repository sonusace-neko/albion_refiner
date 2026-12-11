import 'dart:convert';

class ChainStep {
  final int tier;
  double rawAvailable = 0;
  double? actualRaw, actualStation;
  bool? stationEstimated;
  double rawPrice = 0, returnRate = 36.7, stationRate = 0, nutrition = 0;
  double? actualOutput, actualLower, actualAddedCost;
  ChainStep(this.tier);
  int get rawPerCraft => tier <= 4
      ? 2
      : tier == 5
          ? 3
          : tier == 6
              ? 4
              : 5;
  bool get done => actualOutput != null;
  Map<String, dynamic> toJson() => {
        'tier': tier,
        'rawAvailable': rawAvailable,
        'actualRaw': actualRaw,
        'actualStation': actualStation,
        'stationEstimated': stationEstimated,
        'rawPrice': rawPrice,
        'returnRate': returnRate,
        'stationRate': stationRate,
        'nutrition': nutrition,
        'actualOutput': actualOutput,
        'actualLower': actualLower,
        'actualAddedCost': actualAddedCost
      };
  factory ChainStep.fromJson(Map<String, dynamic> j) {
    final s = ChainStep(j['tier'] as int);
    s.rawAvailable = (j['rawAvailable'] as num?)?.toDouble() ?? 0;
    s.actualRaw = (j['actualRaw'] as num?)?.toDouble();
    s.actualStation = (j['actualStation'] as num?)?.toDouble();
    s.stationEstimated = j['stationEstimated'] as bool?;
    s.rawPrice = (j['rawPrice'] as num).toDouble();
    s.returnRate = (j['returnRate'] as num).toDouble();
    s.stationRate = (j['stationRate'] as num).toDouble();
    s.nutrition = (j['nutrition'] as num).toDouble();
    s.actualOutput = (j['actualOutput'] as num?)?.toDouble();
    s.actualLower = (j['actualLower'] as num?)?.toDouble();
    s.actualAddedCost = (j['actualAddedCost'] as num?)?.toDouble();
    return s;
  }
}

class RefiningChain {
  int material = 0, start = 4, end = 5, enchantment = 0;
  double startingQuantity = 1000;
  double target = 0,
      startingPrice = 0,
      sellPrice = 0,
      saleTax = 8,
      setupFee = 2.5;
  bool sellOrder = true;
  double soldQuantity = 0, saleReceived = 0;
  final Map<int, ChainStep> tiers = {
    for (var t = 3; t <= 8; t++) t: ChainStep(t)
  };
  List<ChainStep> get steps => [for (var t = start; t <= end; t++) tiers[t]!];
  int get outputPerCraft => material == 4 ? _stoneMultiplier : 1;
  int get lowerPerCraft => outputPerCraft;
  int get _stoneMultiplier => switch (enchantment) {
        1 => 2,
        2 => 4,
        3 => 8,
        _ => 1,
      };
  int get minimumStart => enchantment == 0 ? 3 : 4;
  int rawEnchantment(int tier) => tier >= 4 ? enchantment : 0;
  int lowerEnchantment(int tier) =>
      material != 4 && tier >= 5 ? enchantment : 0;
  String outputTierName(int tier) {
    final level = material == 4 ? 0 : (tier >= 4 ? enchantment : 0);
    return 'T$tier${level == 0 ? '' : '.$level'}';
  }

  String rawTierName(int tier) {
    final level = rawEnchantment(tier);
    return 'T$tier${level == 0 ? '' : '.$level'}';
  }

  String lowerTierName(int tier) {
    final level = lowerEnchantment(tier + 1);
    return 'T$tier${level == 0 ? '' : '.$level'}';
  }

  bool get hasRecords => tiers.values.any((s) => s.done);
  bool get complete => steps.every((s) => s.done);
  void clearRecords() {
    for (final s in tiers.values) {
      s.actualOutput = s.actualLower = s.actualAddedCost = null;
      s.actualRaw = s.actualStation = null;
      s.stationEstimated = null;
    }
    soldQuantity = saleReceived = 0;
  }

  String encode() => jsonEncode({
        'version': 3,
        'startingQuantity': startingQuantity,
        'material': material,
        'enchantment': enchantment,
        'start': start,
        'end': end,
        'target': target,
        'startingPrice': startingPrice,
        'sellPrice': sellPrice,
        'saleTax': saleTax,
        'setupFee': setupFee,
        'sellOrder': sellOrder,
        'soldQuantity': soldQuantity,
        'saleReceived': saleReceived,
        'tiers': tiers.values.map((s) => s.toJson()).toList()
      });
  factory RefiningChain.decode(String value) {
    final j = jsonDecode(value) as Map<String, dynamic>;
    final c = RefiningChain();
    c.material = j['material'] as int;
    c.enchantment = (j['enchantment'] as int?) ?? 0;
    c.start = j['start'] as int;
    c.end = j['end'] as int;
    if (c.material < 0 ||
        c.material > 4 ||
        c.enchantment < 0 ||
        c.enchantment > (c.material == 4 ? 3 : 4) ||
        c.start < (c.enchantment == 0 ? 3 : 4) ||
        c.end > 8 ||
        c.start > c.end) {
      throw const FormatException('Invalid chain');
    }
    for (final s in j['tiers'] as List) {
      final step = ChainStep.fromJson(Map<String, dynamic>.from(s as Map));
      c.tiers[step.tier] = step;
    }
    c.target = (j['target'] as num).toDouble();
    c.startingPrice = (j['startingPrice'] as num).toDouble();
    c.sellPrice = (j['sellPrice'] as num).toDouble();
    c.saleTax = (j['saleTax'] as num).toDouble();
    c.setupFee = (j['setupFee'] as num).toDouble();
    c.sellOrder = j['sellOrder'] as bool;
    c.soldQuantity = (j['soldQuantity'] as num).toDouble();
    c.saleReceived = (j['saleReceived'] as num).toDouble();
    if ((j['version'] as int? ?? 1) >= 2) {
      c.startingQuantity = (j['startingQuantity'] as num).toDouble();
    } else {
      // Preserve old records and their cost basis. Infer stock for old plans.
      var needed = c.target;
      for (final step in c.steps.reversed) {
        step.rawAvailable =
            (needed * (1 - step.returnRate / 100) * step.rawPerCraft)
                .ceilToDouble();
        needed *= 1 - step.returnRate / 100;
      }
      c.startingQuantity = c.steps.first.actualLower ?? needed.ceilToDouble();
    }
    return c;
  }
  RefiningChain();
}

class ChainEstimate {
  final ChainStep step;
  final double crafts, output, raw, lower, station, addedCost, unitCost;
  const ChainEstimate(this.step, this.crafts, this.output, this.raw, this.lower,
      this.station, this.addedCost, this.unitCost);
}

class ChainInventory {
  final int tier;
  final double quantity, unitCost;
  const ChainInventory(this.tier, this.quantity, this.unitCost);
}

class ChainLedger {
  final double invested, realizedProfit;
  final List<ChainInventory> inventory;
  const ChainLedger(this.invested, this.realizedProfit, this.inventory);
}

class ChainStepBreakdown {
  final ChainStep step;
  final int outputPerCraft, lowerPerCraft;
  final double lowerStarting, lowerUnitCost, outputUnitCost;
  const ChainStepBreakdown(this.step, this.outputPerCraft, this.lowerPerCraft,
      this.lowerStarting, this.lowerUnitCost, this.outputUnitCost);
  double get crafts => step.actualOutput! / outputPerCraft;
  double get rawGross => crafts * step.rawPerCraft;
  double get lowerGross => crafts * lowerPerCraft;
  double? get rawReturned =>
      step.actualRaw == null || step.actualRaw! > rawGross
          ? null
          : rawGross - step.actualRaw!;
  double? get lowerReturned =>
      step.actualLower! > lowerGross ? null : lowerGross - step.actualLower!;
  double? get rawReturnRate =>
      rawReturned == null ? null : rawReturned! / rawGross * 100;
  double? get lowerReturnRate =>
      lowerReturned == null ? null : lowerReturned! / lowerGross * 100;
  double? get rawRemaining =>
      step.actualRaw == null || step.actualRaw! > step.rawAvailable
          ? null
          : step.rawAvailable - step.actualRaw!;
  double get lowerRemaining => lowerStarting - step.actualLower!;
  double? get rawCost =>
      step.actualRaw == null ? null : step.actualRaw! * step.rawPrice;
  double? get rawRemainingValue =>
      rawRemaining == null ? null : rawRemaining! * step.rawPrice;
  double get lowerCost => step.actualLower! * lowerUnitCost;
  double get lowerRemainingValue => lowerRemaining * lowerUnitCost;
  double get outputCost => step.actualOutput! * outputUnitCost;
  double? get extraCost => rawCost == null || step.actualStation == null
      ? null
      : step.actualAddedCost! - rawCost! - step.actualStation!;
}

class ChainBreakdown {
  final List<ChainStepBreakdown> steps;
  final ChainLedger ledger;
  final RefiningChain chain;
  const ChainBreakdown(this.chain, this.steps, this.ledger);
  bool get rawStockKnown => steps.every((r) => r.rawRemaining != null);
  double? get rawLeftoverValue => rawStockKnown
      ? steps.fold<double>(0, (v, r) => v + r.rawRemainingValue!)
      : null;
  double? get startingMaterialsValue => rawStockKnown
      ? chain.startingQuantity * chain.startingPrice +
          steps.fold<double>(
              0, (v, r) => v + r.step.rawAvailable * r.step.rawPrice)
      : null;
  double? get rawConsumedValue => steps.every((r) => r.rawCost != null)
      ? steps.fold<double>(0, (v, r) => v + r.rawCost!)
      : null;
  double? get stationTotal => steps.every((r) => r.step.actualStation != null)
      ? steps.fold<double>(0, (v, r) => v + r.step.actualStation!)
      : null;
  double get addedTotal =>
      steps.fold<double>(0, (v, r) => v + r.step.actualAddedCost!);
  double? get totalInvestment =>
      startingMaterialsValue == null || rawConsumedValue == null
          ? null
          : startingMaterialsValue! + addedTotal - rawConsumedValue!;
  double get refinedInventoryValue => ledger.inventory
      .fold<double>(0, (v, stock) => v + stock.quantity * stock.unitCost);
  double? get allInventoryValue => rawLeftoverValue == null
      ? null
      : rawLeftoverValue! + refinedInventoryValue;
  double? get realizedRoi {
    if (chain.soldQuantity == 0 || steps.isEmpty) return null;
    final cost = chain.soldQuantity * steps.last.outputUnitCost;
    return cost > 0 ? ledger.realizedProfit / cost * 100 : null;
  }
}

class ChainCalculator {
  static List<ChainEstimate> plan(RefiningChain c) {
    if (c.start < 3 ||
        c.start < c.minimumStart ||
        c.start > 8 ||
        c.end < c.start ||
        c.end > 8 ||
        [c.startingPrice, c.sellPrice, c.saleTax, c.setupFee]
            .any((v) => !v.isFinite) ||
        !c.target.isFinite ||
        c.material < 0 ||
        c.material > 4 ||
        c.enchantment < 0 ||
        c.enchantment > (c.material == 4 ? 3 : 4) ||
        c.target < 0 ||
        !c.startingQuantity.isFinite ||
        c.startingQuantity <= 0 ||
        c.startingQuantity != c.startingQuantity.roundToDouble() ||
        c.target != c.target.roundToDouble() ||
        c.startingPrice < 0 ||
        c.sellPrice < 0 ||
        c.saleTax < 0 ||
        c.setupFee < 0 ||
        c.saleTax + (c.sellOrder ? c.setupFee : 0) >= 100) {
      throw ArgumentError(
          'Enter your starting material quantity above 0 and valid prices and fees.');
    }
    var available = c.startingQuantity;
    var lowerCost = c.startingPrice;
    final rows = <ChainEstimate>[];
    for (final s in c.steps) {
      if ([s.rawAvailable, s.returnRate, s.rawPrice, s.stationRate, s.nutrition]
              .any((v) => !v.isFinite) ||
          s.rawAvailable < 0 ||
          s.rawAvailable != s.rawAvailable.roundToDouble() ||
          s.returnRate < 0 ||
          s.returnRate >= 100 ||
          s.rawPrice < 0 ||
          s.stationRate < 0 ||
          s.nutrition < 0) {
        throw ArgumentError(
            'Check quantities, prices and return rate for T${s.tier}.');
      }
      if (!s.done && s.stationRate > 0 && s.nutrition <= 0) {
        throw ArgumentError(
            'Add nutrition per craft for T${s.tier}, or enter 0 for a free station.');
      }
      final spent = 1 - s.returnRate / 100;
      final outputPerCraft = c.outputPerCraft, lowerPerCraft = c.lowerPerCraft;
      var crafts = s.done
          ? s.actualOutput! / outputPerCraft
          : (s.rawAvailable / (s.rawPerCraft * spent))
              .clamp(0, available / (lowerPerCraft * spent))
              .toDouble();
      // An expected-value projection cannot start without one complete recipe.
      if (!s.done &&
          (s.rawAvailable < s.rawPerCraft || available < lowerPerCraft)) {
        crafts = 0;
      }
      final output = s.done ? s.actualOutput! : crafts * outputPerCraft;
      final lower = s.done ? s.actualLower! : crafts * lowerPerCraft * spent;
      final raw = s.done
          ? (s.actualRaw ?? crafts * s.rawPerCraft * spent)
          : crafts * s.rawPerCraft * spent;
      final station = s.done
          ? (s.actualStation ?? 0)
          : crafts * s.nutrition * s.stationRate / 100;
      final added = s.done ? s.actualAddedCost! : raw * s.rawPrice + station;
      lowerCost = output == 0 ? 0 : (lower * lowerCost + added) / output;
      rows.add(ChainEstimate(
          s, crafts, output, raw, lower, station, added, lowerCost));
      available = output;
    }
    return rows;
  }

  static double addedCost(ChainStep step, double rawConsumed, double output,
      {double? stationOverride, double extra = 0, double? crafts}) {
    final craftCount = crafts ?? output;
    final station =
        stationOverride ?? craftCount * step.nutrition * step.stationRate / 100;
    if ([rawConsumed, output, station, extra, step.rawPrice, craftCount]
            .any((v) => !v.isFinite || v < 0) ||
        rawConsumed != rawConsumed.roundToDouble() ||
        output <= 0 ||
        output != output.roundToDouble()) {
      throw ArgumentError('Enter whole item quantities and nonnegative costs.');
    }
    if (stationOverride == null &&
        step.stationRate > 0 &&
        step.nutrition <= 0) {
      throw ArgumentError(
          'Add nutrition per craft or enter the total station charge.');
    }
    return rawConsumed * step.rawPrice + station + extra;
  }

  static void recordRemaining(RefiningChain c, ChainStep step,
      {required double output,
      required double rawRemaining,
      required double lowerRemaining,
      double? stationCharge,
      double extra = 0}) {
    final lowerStarting = step.tier == c.start
        ? c.startingQuantity
        : c.tiers[step.tier - 1]!.actualOutput;
    if (step.done ||
        lowerStarting == null ||
        [output, rawRemaining, lowerRemaining, lowerStarting, step.rawAvailable]
            .any((v) => !v.isFinite || v < 0 || v != v.roundToDouble()) ||
        output <= 0 ||
        lowerStarting <= 0 ||
        rawRemaining > step.rawAvailable ||
        lowerRemaining > lowerStarting) {
      throw ArgumentError(
          'Enter whole quantities. Remaining materials cannot exceed the quantities you started with. Record the previous tier first.');
    }
    final raw = step.rawAvailable - rawRemaining,
        lower = lowerStarting - lowerRemaining;
    final outputPerCraft = c.outputPerCraft,
        lowerPerCraft = c.lowerPerCraft,
        crafts = output / outputPerCraft;
    if (output % outputPerCraft != 0 ||
        raw > crafts * step.rawPerCraft ||
        lower > crafts * lowerPerCraft) {
      throw ArgumentError(
          'These quantities do not match the recipe. Check finished output and include all reuse passes and remaining materials.');
    }
    final cost = addedCost(step, raw, output,
        stationOverride: stationCharge, extra: extra, crafts: crafts);
    step.actualOutput = output;
    step.actualRaw = raw;
    step.actualLower = lower;
    step.actualStation =
        stationCharge ?? crafts * step.nutrition * step.stationRate / 100;
    step.stationEstimated = stationCharge == null;
    step.actualAddedCost = cost;
  }

  static ChainBreakdown breakdown(RefiningChain c) {
    final actualLedger = ledger(c);
    var lowerStarting = c.startingQuantity, lowerUnitCost = c.startingPrice;
    final rows = <ChainStepBreakdown>[];
    for (final step in c.steps) {
      if (!step.done) break;
      final unitCost =
          (step.actualLower! * lowerUnitCost + step.actualAddedCost!) /
              step.actualOutput!;
      rows.add(ChainStepBreakdown(step, c.outputPerCraft, c.lowerPerCraft,
          lowerStarting, lowerUnitCost, unitCost));
      lowerStarting = step.actualOutput!;
      lowerUnitCost = unitCost;
    }
    return ChainBreakdown(c, rows, actualLedger);
  }

  static ChainLedger ledger(RefiningChain c) {
    if (!c.startingPrice.isFinite ||
        c.startingPrice < 0 ||
        !c.soldQuantity.isFinite ||
        !c.saleReceived.isFinite) {
      throw ArgumentError('Enter valid material costs and sale totals.');
    }
    if (!c.startingQuantity.isFinite ||
        c.startingQuantity < 0 ||
        c.startingQuantity != c.startingQuantity.roundToDouble()) {
      throw ArgumentError('Enter a whole starting material quantity.');
    }
    var previousCost = c.startingPrice,
        invested = c.startingQuantity * c.startingPrice;
    final inventory = <ChainInventory>[
      ChainInventory(c.start - 1, c.startingQuantity, c.startingPrice)
    ];
    var foundPlanned = false;
    for (final s in c.steps) {
      if (!s.done) {
        foundPlanned = true;
        continue;
      }
      if (foundPlanned) throw ArgumentError('Record the lower tier first.');
      if (s.actualLower == null || s.actualAddedCost == null) {
        throw ArgumentError('Complete the actual refining record.');
      }
      final output = s.actualOutput!,
          lower = s.actualLower!,
          added = s.actualAddedCost!;
      if (![output, lower, added].every((v) => v.isFinite) ||
          output <= 0 ||
          output != output.roundToDouble() ||
          lower < 0 ||
          lower != lower.roundToDouble() ||
          added < 0) {
        throw ArgumentError('Use whole item quantities and nonnegative costs.');
      }
      if (inventory.isNotEmpty) {
        final previous = inventory.removeLast();
        if (lower > previous.quantity) {
          throw ArgumentError(
              'Not enough ${c.lowerTierName(s.tier - 1)} inventory. Undo the previous tier and record its full output, or check the lower-tier consumption.');
        }
        inventory.add(ChainInventory(
            previous.tier, previous.quantity - lower, previous.unitCost));
      }
      invested += added;
      previousCost = (lower * previousCost + added) / output;
      inventory.add(ChainInventory(s.tier, output, previousCost));
    }
    if ((c.soldQuantity == 0 && c.saleReceived != 0) ||
        c.soldQuantity < 0 ||
        c.soldQuantity != c.soldQuantity.roundToDouble() ||
        c.saleReceived < 0 ||
        (c.soldQuantity > 0 &&
            (!c.complete || c.soldQuantity > inventory.last.quantity))) {
      throw ArgumentError(
          'Sale quantity cannot exceed the final-tier inventory.');
    }
    var profit = 0.0;
    if (c.soldQuantity > 0) {
      final finalStock = inventory.removeLast();
      profit = c.saleReceived - c.soldQuantity * finalStock.unitCost;
      inventory.add(ChainInventory(finalStock.tier,
          finalStock.quantity - c.soldQuantity, finalStock.unitCost));
    }
    return ChainLedger(invested, profit, inventory);
  }
}
