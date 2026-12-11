part of 'main.dart';

class ChainPage extends StatefulWidget {
  const ChainPage({super.key});
  @override
  State<ChainPage> createState() => _ChainPageState();
}

class _ChainPageState extends State<ChainPage> {
  RefiningChain chain = RefiningChain();
  bool ready = false;
  int revision = 0;
  String? storageError;
  static const products = [
    'planks',
    'metal bars',
    'cloth',
    'leather',
    'stone blocks'
  ];

  @override
  void initState() {
    super.initState();
    loadChain();
  }

  Future<void> loadChain() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('albion_chain_v1');
    if (saved != null) {
      try {
        final restored = RefiningChain.decode(saved);
        ChainCalculator.ledger(restored);
        chain = restored;
      } catch (_) {
        storageError =
            'The saved chain could not be opened. A new plan is ready below.';
      }
    }
    if (mounted) setState(() => ready = true);
  }

  void update(void Function() change) {
    setState(change);
    final snapshot = chain.encode();
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setString('albion_chain_v1', snapshot));
  }

  String amount(num value, {int decimals = 1}) {
    if (!value.isFinite) return '—';
    final parts = value.toStringAsFixed(decimals).split('.');
    final whole = parts.first
        .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
    return parts.length == 1 ? whole : '$whole.${parts.last}';
  }

  Widget card(String title, List<Widget> children) => Card(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              decoration: const BoxDecoration(
                  color: Color(0xFFEADDc1),
                  border: Border(bottom: BorderSide(color: Color(0xFFC6AC7B)))),
              child: Text(title,
                  style: const TextStyle(
                      fontFamily: 'ForgeSerif',
                      fontSize: 20,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF713126)))),
          Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: children)),
        ]),
      );
  Widget pair(Widget left, Widget right) => LayoutBuilder(
      builder: (context, bounds) =>
          bounds.maxWidth < 480 * MediaQuery.textScalerOf(context).scale(1)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [left, const SizedBox(height: 12), right])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: left),
                  const SizedBox(width: 20),
                  Expanded(child: right)
                ]));
  Widget input(String label, double value, ValueChanged<double> onChanged,
          {String? help, bool enabled = true}) =>
      _NumberField(
        key: ValueKey('$revision-$label'),
        label: label,
        value: value,
        help: help,
        enabled: enabled,
        onChanged: (v) => update(() => onChanged(v)),
      );
  Widget detail(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Text('$label: $value', style: const TextStyle(height: 1.5)),
      );
  Widget tierPicker(String label, int value, ValueChanged<int> changed) =>
      DropdownButtonFormField<int>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (var tier =
                  label == 'Final tier' ? chain.start : chain.minimumStart;
              tier <= 8;
              tier++)
            DropdownMenuItem(
                value: tier,
                child: Text(label == 'Materials tier'
                    ? chain.lowerTierName(tier - 1)
                    : chain.outputTierName(tier)))
        ],
        onChanged: chain.hasRecords
            ? null
            : (v) {
                if (v != null) update(() => changed(v));
              },
      );

  Future<void> record(ChainStep step, ChainEstimate? estimate) async {
    final available = step.tier == chain.start
        ? chain.startingQuantity
        : chain.tiers[step.tier - 1]!.actualOutput;
    if (available == null) return;
    final output = TextEditingController();
    final lower = TextEditingController();
    final raw = TextEditingController();
    final station = TextEditingController();
    final extra = TextEditingController(text: '0');
    String? error;
    await showDialog<void>(
        context: context,
        builder: (context) => StatefulBuilder(
              builder: (context, refresh) {
                Widget actualInput(String label,
                        TextEditingController controller, String help) =>
                    dialogInput(label, controller, help,
                        onChanged: (_) => refresh(() {}));
                final o = double.tryParse(output.text),
                    rawLeft = double.tryParse(raw.text);
                final r = rawLeft == null ? null : step.rawAvailable - rawLeft;
                final fee =
                    station.text.isEmpty ? null : double.tryParse(station.text);
                double? total;
                try {
                  if (o != null && r != null) {
                    total = ChainCalculator.addedCost(step, r, o,
                        stationOverride: fee,
                        extra: double.tryParse(extra.text) ?? 0,
                        crafts: o / chain.outputPerCraft);
                  }
                } on ArgumentError {/* Validation is shown on save. */}
                return AlertDialog(
                  title: Text(
                      'Record ${chain.outputTierName(step.tier)} refining'),
                  content: SizedBox(
                      width: 440,
                      child: SingleChildScrollView(
                          child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                              'Started with ${amount(step.rawAvailable, decimals: 0)} ${chain.rawTierName(step.tier)} raw and ${amount(available, decimals: 0)} ${chain.lowerTierName(step.tier - 1)} ${products[chain.material]}. Combine ALL reuse passes into one record. Do not mix in purchases or unrelated inventory changes.'),
                          const SizedBox(height: 12),
                          actualInput('Finished items made', output,
                              'Actual whole number of refined items produced. Each refining cycle produces ${chain.outputPerCraft} item${chain.outputPerCraft == 1 ? '' : 's'}.'),
                          const SizedBox(height: 12),
                          actualInput('Raw materials remaining', raw,
                              'Count the raw materials left after ALL reuse passes, including returned and unused stock. Consumption is calculated from your starting raw quantity. No manual cost calculation is needed.'),
                          const SizedBox(height: 12),
                          actualInput(
                              '${chain.lowerTierName(step.tier - 1)} refined materials remaining',
                              lower,
                              'Count the lower-tier refined materials left after ALL reuse passes. The app subtracts this from the starting quantity and carries the consumed items’ cost forward automatically.'),
                          const SizedBox(height: 12),
                          actualInput(
                              'Total station silver paid (optional)',
                              station,
                              'For an exact charge, add every station payment across all reuse passes and enter the total here. Leave blank to estimate from output, nutrition and the station rate. Enter 0 only if the whole session was free.'),
                          const Text(
                              'Enter the sum of all reuse payments for exact fees. Blank uses an estimate.',
                              style: TextStyle(fontSize: 12, height: 1.5)),
                          ExpansionTile(
                              title: const Text('Extra expenses (optional)'),
                              tilePadding: EdgeInsets.zero,
                              children: [
                                actualInput('Extra expenses (silver)', extra,
                                    'Optional transport, meals or other expenses for this tier. Exclude material costs and station payments: they are already counted.'),
                              ]),
                          const SizedBox(height: 12),
                          _Stat(
                              title: 'Added cost · calculated automatically',
                              value: total == null
                                  ? 'Enter actual quantities'
                                  : '${amount(total)} silver'),
                          Text(
                              'Raw cost = consumed quantity × ${amount(step.rawPrice, decimals: 2)} silver. Lower-tier cost is carried separately.',
                              style:
                                  const TextStyle(fontSize: 12, height: 1.5)),
                          if (error != null)
                            Text(error!,
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error)),
                        ],
                      ))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () {
                          final l = double.tryParse(lower.text),
                              e = double.tryParse(extra.text);
                          if (o == null ||
                              rawLeft == null ||
                              l == null ||
                              e == null ||
                              (station.text.isNotEmpty && fee == null)) {
                            refresh(() => error =
                                'Enter output, remaining raw and remaining refined materials as whole numbers.');
                            return;
                          }
                          try {
                            // Validation completes before this mutates the record.
                            ChainCalculator.recordRemaining(chain, step,
                                output: o,
                                rawRemaining: rawLeft,
                                lowerRemaining: l,
                                stationCharge: fee,
                                extra: e);
                            update(() {});
                            Navigator.pop(context);
                          } on ArgumentError catch (e) {
                            refresh(() => error = e.message.toString());
                          }
                        },
                        child: const Text('Save actual result'))
                  ],
                );
              },
            ));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    output.dispose();
    lower.dispose();
    raw.dispose();
    station.dispose();
    extra.dispose();
  }

  Widget dialogInput(
          String label, TextEditingController controller, String help,
          {ValueChanged<String>? onChanged}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: Text(label)),
            _FieldHelp(label: label, help: help)
          ]),
          TextField(
              key: ValueKey('chain-dialog-$label'),
              controller: controller,
              onChanged: onChanged,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
              ],
              decoration: InputDecoration(
                  hintText: 'Enter actual amount', semanticCounterText: label))
        ],
      );

  Future<void> recordSale() async {
    final quantity = TextEditingController();
    final received = TextEditingController();
    String? error;
    await showDialog<void>(
        context: context,
        builder: (context) => StatefulBuilder(
            builder: (context, refresh) => AlertDialog(
                  title: const Text('Record final-tier sale'),
                  content: SizedBox(
                      width: 420,
                      child: SingleChildScrollView(
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                            Text(
                                'Available: ${amount(chain.steps.last.actualOutput! - chain.soldQuantity, decimals: 0)} ${chain.outputTierName(chain.end)} ${products[chain.material]}.'),
                            const SizedBox(height: 12),
                            dialogInput('Items sold', quantity,
                                'Whole number of final-tier items sold in this transaction. Partial sales are supported; the remainder stays in inventory.'),
                            const SizedBox(height: 16),
                            dialogInput('Net silver received', received,
                                'Total silver from this sale after sales tax and all related listing or update fees. These are actual net proceeds; the calculator will not deduct taxes again.'),
                            if (error != null)
                              Text(error!,
                                  style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error)),
                          ]))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () {
                          final q = double.tryParse(quantity.text),
                              r = double.tryParse(received.text);
                          if (q == null ||
                              r == null ||
                              !q.isFinite ||
                              !r.isFinite ||
                              q <= 0 ||
                              q != q.roundToDouble() ||
                              r < 0 ||
                              q >
                                  chain.steps.last.actualOutput! -
                                      chain.soldQuantity) {
                            refresh(() => error =
                                'Enter a valid sale quantity within your inventory and nonnegative net silver.');
                            return;
                          }
                          update(() {
                            chain.soldQuantity += q;
                            chain.saleReceived += r;
                          });
                          Navigator.pop(context);
                        },
                        child: const Text('Save sale'))
                  ],
                )));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    quantity.dispose();
    received.dispose();
  }

  Future<void> clear() async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('Start a new chain?'),
              content: const Text(
                  'This clears this chain’s recorded refining and sales. Your prices and plan will stay.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Keep chain')),
                FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Clear records'))
              ],
            ));
    if (confirmed == true) {
      update(() {
        chain.clearRecords();
        revision++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ready) return const Center(child: CircularProgressIndicator());
    List<ChainEstimate>? plan;
    String? planError;
    try {
      plan = ChainCalculator.plan(chain);
    } on ArgumentError catch (e) {
      planError = e.message.toString();
    }
    ChainLedger ledger;
    String? ledgerError;
    try {
      ledger = ChainCalculator.ledger(chain);
    } on ArgumentError catch (e) {
      ledger = const ChainLedger(0, 0, []);
      ledgerError = e.message.toString();
    }
    ChainBreakdown? breakdown;
    if (ledgerError == null) breakdown = ChainCalculator.breakdown(chain);
    final locked = chain.hasRecords;
    final done = chain.steps.where((s) => s.done).length;
    return SafeArea(
        child: Center(
            child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 900),
      child: ListView(
        padding: const EdgeInsets.all(16),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          const _ForgeBanner(),
          if (storageError != null) Text(storageError!),
          card('1 · Materials you already have', [
            DropdownButtonFormField<int>(
                key: ValueKey('chain-resource-${chain.material}'),
                initialValue: chain.material,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Resource'),
                items: [
                  for (var i = 0; i < products.length; i++)
                    DropdownMenuItem(value: i, child: Text(products[i]))
                ],
                onChanged: locked
                    ? null
                    : (v) {
                        if (v != null) {
                          update(() {
                            chain.material = v;
                            if (v == 4 && chain.enchantment > 3) {
                              chain.enchantment = 3;
                            }
                          });
                        }
                      }),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
                key: ValueKey(
                    'chain-enchantment-${chain.enchantment}-${chain.material}'),
                initialValue: chain.enchantment,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Enchantment'),
                items: [
                  const DropdownMenuItem(value: 0, child: Text('.0 · Normal')),
                  for (var level = 1;
                      level <= (chain.material == 4 ? 3 : 4);
                      level++)
                    DropdownMenuItem(value: level, child: Text('.$level')),
                ],
                onChanged: locked
                    ? null
                    : (value) {
                        if (value != null) {
                          update(() {
                            chain.enchantment = value;
                            if (chain.start < chain.minimumStart) {
                              chain.start = chain.minimumStart;
                            }
                            if (chain.end < chain.start) {
                              chain.end = chain.start;
                            }
                          });
                        }
                      }),
            const SizedBox(height: 16),
            pair(
                tierPicker('Materials tier', chain.start, (v) {
                  chain.start = v;
                  if (chain.end < v) chain.end = v;
                }),
                tierPicker('Final tier', chain.end, (v) {
                  chain.end = v;
                  if (chain.start > v) chain.start = v;
                })),
            const SizedBox(height: 8),
            input('Refined materials you have', chain.startingQuantity,
                (v) => chain.startingQuantity = v,
                enabled: !locked,
                help:
                    'How many refined items you already own at the selected Materials tier. Start with refined materials and enter their total quantity. For enchanted refining, use the lower-tier enchantment required by the recipe.'),
            const SizedBox(height: 8),
            input('Starting ${chain.lowerTierName(chain.start - 1)} price',
                chain.startingPrice, (v) => chain.startingPrice = v,
                enabled: !locked,
                help:
                    'Silver value per refined item you already have, including purchase fees or its previous production cost. This values your starting inventory; its cost is carried forward automatically. Banked and gathered materials still have value.'),
            const SizedBox(height: 8),
            Text(
                'You have ${chain.lowerTierName(chain.start - 1)} ${products[chain.material]}. Next: refine ${chain.outputTierName(chain.start)}. ${chain.material == 4 && chain.enchantment > 0 ? 'Enchanted stone makes ${chain.outputPerCraft} normal blocks per cycle.' : chain.enchantment > 0 && chain.start == 4 ? 'T4 uses normal T3 refined materials; T5 and above use the matching enchantment.' : chain.enchantment > 0 ? 'Use the matching enchantment on the previous tier.' : 'Unenchanted recipes use normal materials.'}'),
            if (locked) ...[
              const SizedBox(height: 12),
              const Text(
                  'Chain setup is locked while records exist. Start a new chain to change it.'),
              TextButton(
                  onPressed: clear, child: const Text('Start a new chain'))
            ],
          ]),
          card('2 · Plan each tier', [
            const Text(
                'Enter the raw materials available at each tier and their price. Output flows into the next tier automatically. Include purchase fees in material prices; use station fee 0 only for a free station.'),
            const SizedBox(height: 12),
            for (final step in chain.steps) ...[
              tierCard(step, plan?.where((r) => r.step.tier == step.tier).first,
                  step.done),
            ],
          ]),
          actualBreakdown(breakdown),
          card('4 · Final output & sale', [
            input('Final items wanted (optional)', chain.target,
                (v) => chain.target = v,
                help:
                    'Optional target to compare with your expected final output. Enter 0 for no target. This does not change how many materials you own or the estimated output.'),
            const SizedBox(height: 12),
            if (plan != null) ...[
              _Stat(
                  title: chain.complete
                      ? 'Recorded final output'
                      : 'Expected final output',
                  value:
                      '${amount(plan.last.output)} ${chain.outputTierName(chain.end)} ${products[chain.material]}'),
              if (chain.target > 0)
                detail(
                    'Target check',
                    plan.last.output >= chain.target
                        ? (chain.complete
                            ? 'Recorded output meets your target.'
                            : 'Enough materials for your target (on average).')
                        : 'About ${amount(chain.target - plan.last.output)} items below your target.'),
            ],
            pair(
                input('Finished product sell price', chain.sellPrice,
                    (v) => chain.sellPrice = v),
                input('Market sales tax (%)', chain.saleTax,
                    (v) => chain.saleTax = v)),
            const SizedBox(height: 12),
            DropdownButtonFormField<bool>(
                initialValue: chain.sellOrder,
                decoration: const InputDecoration(
                    labelText: 'Selling method',
                    suffixIcon: _FieldHelp(
                        label: 'Selling method',
                        help:
                            'Instant sell uses existing buy orders and pays sales tax. Sell order adds the listing setup fee and may take time to fill. Only the final product is sold in this plan.')),
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: true, child: Text('Sell order')),
                  DropdownMenuItem(value: false, child: Text('Instant sell'))
                ],
                onChanged: (v) {
                  if (v != null) update(() => chain.sellOrder = v);
                }),
            if (chain.sellOrder)
              input('Order setup fee (%)', chain.setupFee,
                  (v) => chain.setupFee = v),
            const Divider(height: 28),
            if (planError != null)
              Text(planError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            if (plan != null) ...[
              detail(
                  chain.complete
                      ? 'Recorded production cost of final output'
                      : 'Expected material + station cost',
                  '${amount(plan.last.unitCost * plan.last.output)} silver'),
              detail('Expected final sale after fees',
                  '${amount(plan.last.output * chain.sellPrice * (1 - (chain.saleTax + (chain.sellOrder ? chain.setupFee : 0)) / 100))} silver'),
              _ProfitStat(
                  title: chain.complete
                      ? 'Expected profit · recorded production cost'
                      : 'Expected chain profit',
                  amount: plan.last.output > 0
                      ? plan.last.output *
                          (chain.sellPrice *
                                  (1 -
                                      (chain.saleTax +
                                              (chain.sellOrder
                                                  ? chain.setupFee
                                                  : 0)) /
                                          100) -
                              plan.last.unitCost)
                      : null,
                  pendingMessage: 'Add materials to calculate'),
              const SizedBox(height: 12),
              metric(
                  'Expected ROI on final output',
                  plan.last.unitCost > 0
                      ? '${amount((chain.sellPrice * (1 - (chain.saleTax + (chain.sellOrder ? chain.setupFee : 0)) / 100) - plan.last.unitCost) / plan.last.unitCost * 100, decimals: 2)}%'
                      : '— (no production cost)',
                  'Expected profit divided by the cost of the final output. Includes consumed materials and production fees; excludes unused stock. It becomes realized ROI only after an actual sale is recorded.'),
              const SizedBox(height: 12),
              Text(chain.complete
                  ? 'Production costs use your actual recorded quantities and fees. Sale proceeds and ROI remain estimates until you record an actual sale. Leftover materials stay separate from profit.'
                  : 'Estimate uses average returns with repeated reuse. Actual small batches differ. Profit here is for the final output only; leftover materials keep their value in inventory. No intermediate sales are counted.'),
            ],
          ]),
          card('5 · Your actual progress', [
            if (ledgerError != null)
              Text(ledgerError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            Text('$done of ${chain.steps.length} tiers refined',
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: done / chain.steps.length),
            const SizedBox(height: 12),
            const Text(
                'Record each tier in order using “Record refining” above. Actuals are kept separate from the plan.'),
            if (chain.startingQuantity > 0) ...[
              detail('Recorded material + fee investment',
                  '${amount(ledger.invested)} silver'),
              const Text(
                  'Includes your starting refined inventory at its entered value, plus recorded raw costs and fees. Unsold and unused refined materials stay in inventory at cost.',
                  style: TextStyle(fontSize: 12, height: 1.5)),
              const SizedBox(height: 12),
              const Text('Remaining output inventory',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              for (final stock in ledger.inventory)
                detail(
                    '${chain.outputTierName(stock.tier)} ${products[chain.material]}',
                    '${amount(stock.quantity, decimals: 0)} · cost ${amount(stock.quantity * stock.unitCost)} silver'),
              detail(
                  'Net silver from recorded sales', amount(chain.saleReceived)),
              _ProfitStat(
                  title: 'Realized profit on sold items',
                  amount: chain.soldQuantity > 0 ? ledger.realizedProfit : null,
                  pendingMessage: 'No sale recorded yet'),
              metric(
                  'Realized ROI on sold items',
                  breakdown?.realizedRoi == null
                      ? (chain.soldQuantity == 0
                          ? '— (record a sale first)'
                          : '— (zero recorded production cost)')
                      : '${amount(breakdown!.realizedRoi!, decimals: 2)}%',
                  'Actual net sale proceeds minus the production cost of the items sold, divided by that sold production cost. Unsold inventory does not count as profit. A zero cost has no defined ROI.'),
              const SizedBox(height: 8),
              const Text(
                  'Unsold inventory is kept at cost and is not counted as profit. This chain records sales of the final tier only.',
                  style: TextStyle(fontSize: 12, height: 1.5)),
            ],
            if (chain.complete &&
                chain.soldQuantity < chain.steps.last.actualOutput!)
              Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: FilledButton.icon(
                      onPressed: recordSale,
                      icon: const Icon(Icons.sell_outlined),
                      label: const Text('Record final-tier sale'))),
            if (chain.complete &&
                chain.soldQuantity == chain.steps.last.actualOutput!)
              const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('Final tier sold · Chain complete',
                      style: TextStyle(fontWeight: FontWeight.w700))),
          ]),
          const _LedgerFooter(),
        ],
      ),
    )));
  }

  Widget metric(String label, String value, String help) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child:
                  Text('$label: $value', style: const TextStyle(height: 1.5))),
          _FieldHelp(label: label, help: help),
        ]),
      );

  Widget breakdownRow(String label, String value,
          {String? help, bool bold = false}) =>
      Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final name = Row(children: [
                Expanded(
                    child: Text(label,
                        style: const TextStyle(
                            color: Color(0xFF6E5940), height: 1.4))),
                if (help != null) _FieldHelp(label: label, help: help)
              ]);
              final number = Text(value,
                  style: TextStyle(
                      fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                      height: 1.4));
              if (constraints.maxWidth < 480 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [name, const SizedBox(height: 3), number]);
              }
              return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(flex: 3, child: name),
                    const SizedBox(width: 20),
                    Expanded(
                        flex: 2,
                        child: Align(
                            alignment: Alignment.centerRight, child: number)),
                  ]);
            },
          ));

  Widget breakdownHeading(String title) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 5),
        child: Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );

  void exportBreakdown() {
    try {
      final date = DateTime.now();
      final report = RefiningReport.fromChain(chain, date);
      final stamp = date
          .toIso8601String()
          .replaceAll(RegExp(r'[^0-9]'), '')
          .substring(0, 14);
      final filename =
          'albion-${reportRawNames[chain.material]}-${chain.lowerTierName(chain.start - 1)}-${chain.outputTierName(chain.end)}-$stamp.pdf';
      final saved = downloadPdf(RefiningPdf.build(report), filename);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(saved
              ? 'PDF download started. Keep this cost record to compare with your sale money later.'
              : 'Open the web app to download your PDF.')));
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Could not export this breakdown. Check the recorded quantities and try again.')));
    }
  }

  Widget actualBreakdown(ChainBreakdown? breakdown) {
    if (breakdown == null || breakdown.steps.isEmpty) {
      return card('3 · Refining breakdown', [
        const Text(
            'Record a session to see what you used, what came back, and what is left.'),
      ]);
    }
    final last = breakdown.steps.last;
    final raw = reportRawNames[chain.material],
        product = products[chain.material];
    String silver(double? value) =>
        value == null ? 'Not recorded' : '${amount(value)} silver';
    String count(double? value) =>
        value == null ? 'Not recorded' : amount(value, decimals: 0);
    final estimated =
        breakdown.steps.any((r) => r.step.stationEstimated == true);
    final unusedValue = breakdown.allInventoryValue == null
        ? null
        : breakdown.allInventoryValue! -
            breakdown.ledger.inventory.last.quantity *
                breakdown.ledger.inventory.last.unitCost;
    return card('3 · Refining breakdown', [
      const Text(
          'Your recorded materials, returns and costs - all reuse passes combined.',
          style: TextStyle(height: 1.5)),
      const SizedBox(height: 12),
      Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: exportBreakdown,
            icon: const Icon(Icons.download_outlined),
            label: const Text('Download PDF'),
          )),
      const Text(
          'Save your costs now. Use this copy to check your profit after selling.',
          style: TextStyle(fontSize: 12, color: Color(0xFF6E5940))),
      breakdownHeading('Materials & costs'),
      breakdownRow('Materials you started with',
          silver(breakdown.startingMaterialsValue),
          help:
              'Full value of your original refined materials and the raw stock for recorded tiers. Intermediate output is carried forward and never counted as another purchase.'),
      breakdownRow('$raw used', silver(breakdown.rawConsumedValue)),
      breakdownRow(
          'Starting $product used', silver(breakdown.steps.first.lowerCost)),
      breakdownRow(estimated ? 'Station fees (estimated)' : 'Station payments',
          silver(breakdown.stationTotal)),
      if (breakdown.stationTotal != null &&
          breakdown.rawConsumedValue != null &&
          (breakdown.addedTotal -
                      breakdown.rawConsumedValue! -
                      breakdown.stationTotal!)
                  .abs() >
              0.001)
        breakdownRow(
            'Other expenses',
            silver(breakdown.addedTotal -
                breakdown.rawConsumedValue! -
                breakdown.stationTotal!)),
      breakdownRow('Starting stock + fees', silver(breakdown.totalInvestment),
          help:
              'The full value of your starting materials plus production fees and extras. Includes materials you still have; this is not the cost of the finished output alone.'),
      breakdownHeading('Leftover materials'),
      for (final row in breakdown.steps)
        if (row.rawRemaining == null || row.rawRemaining! > 0)
          breakdownRow(
              '${chain.rawTierName(row.step.tier)} $raw left',
              row.rawRemaining == null
                  ? 'Not recorded'
                  : '${count(row.rawRemaining)} items - ${silver(row.rawRemainingValue)}'),
      for (final stock in breakdown.ledger.inventory
          .take(breakdown.ledger.inventory.length - 1))
        if (stock.quantity > 0)
          breakdownRow('${chain.outputTierName(stock.tier)} $product left',
              '${count(stock.quantity)} items - ${silver(stock.quantity * stock.unitCost)}'),
      breakdownRow('Leftover value', silver(unusedValue),
          bold: true,
          help:
              'Raw and lower-tier materials still yours, valued at your entered prices or carried production cost. Excludes the latest finished output. Leftovers are not profit or guaranteed sale income.'),
      const Text(
          'This includes returned and unused stock. Leftovers keep their value; they are not profit.',
          style:
              TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF6E5940))),
      breakdownHeading('Returns by tier'),
      const Text('Open a tier to see the quantities and return rates.',
          style: TextStyle(fontSize: 12, color: Color(0xFF6E5940))),
      for (final row in breakdown.steps)
        ExpansionTile(
          key: ValueKey('actual-breakdown-${row.step.tier}'),
          tilePadding: EdgeInsets.zero,
          title: Text(
              '${chain.outputTierName(row.step.tier)} - ${count(row.step.actualOutput)} $product made'),
          subtitle: Text(row.rawReturnRate == null
              ? 'Return rate not recorded'
              : '${amount(row.rawReturnRate!, decimals: 2)}% $raw return rate'),
          children: [
            breakdownRow(
                '$raw used',
                row.step.actualRaw == null
                    ? 'Not recorded'
                    : '${count(row.step.actualRaw)} x ${amount(row.step.rawPrice, decimals: 2)} = ${silver(row.rawCost)}'),
            breakdownRow(
                '${chain.lowerTierName(row.step.tier - 1)} $product used',
                '${count(row.step.actualLower)} x ${amount(row.lowerUnitCost, decimals: 2)} = ${silver(row.lowerCost)}'),
            breakdownRow(
                '$raw returned',
                row.rawReturned == null
                    ? 'Not recorded'
                    : '${count(row.rawReturned)} items',
                help:
                    'Total returned across all reuse passes: gross recipe usage minus net consumption. A returned item can be used again, so this number differs from your final leftovers.'),
            breakdownRow(
                '$raw return rate',
                row.rawReturnRate == null
                    ? 'Not recorded'
                    : '${amount(row.rawReturnRate!, decimals: 2)}%',
                help:
                    'Actual rate = (gross recipe raw usage - raw used) / gross recipe raw usage x 100. Uses recorded quantities from every reuse pass.'),
            breakdownRow(
                '$product returned',
                row.lowerReturned == null
                    ? 'Not recorded'
                    : '${count(row.lowerReturned)} items'),
            breakdownRow(
                '$product return rate',
                row.lowerReturnRate == null
                    ? 'Not recorded'
                    : '${amount(row.lowerReturnRate!, decimals: 2)}%',
                help:
                    'Actual rate = (gross lower-tier recipe usage - lower-tier items used) / gross lower-tier recipe usage x 100.'),
            breakdownRow('Return rate you entered',
                '${amount(row.step.returnRate, decimals: 2)}%'),
            breakdownRow(
                '$raw left after this tier',
                row.rawRemaining == null
                    ? 'Not recorded'
                    : '${count(row.rawRemaining)} items - ${silver(row.rawRemainingValue)}'),
            breakdownRow(
                '${chain.lowerTierName(row.step.tier - 1)} $product left',
                '${count(row.lowerRemaining)} items - ${silver(row.lowerRemainingValue)}'),
            breakdownRow(
                row.step.stationEstimated == true
                    ? 'Station fee (estimated)'
                    : 'Station payment',
                silver(row.step.actualStation)),
            if (row.extraCost != null && row.extraCost!.abs() > 0.001)
              breakdownRow('Other expenses', silver(row.extraCost)),
            breakdownRow('Cost of this output', silver(row.outputCost),
                bold: true),
            const Text(
                'These are the totals at this step. Some output may be used at the next tier.',
                style: TextStyle(fontSize: 12, height: 1.5)),
            const SizedBox(height: 12),
          ],
        ),
      breakdownHeading('Finished materials'),
      breakdownRow('Latest output made',
          '${count(last.step.actualOutput)} ${chain.outputTierName(last.step.tier)} $product'),
      breakdownRow('Still unsold',
          '${count(breakdown.ledger.inventory.last.quantity)} items'),
      _Stat(
          title: chain.complete
              ? 'Cost to make your final output'
              : 'Cost to make your latest output',
          value: silver(last.outputCost)),
      const SizedBox(height: 8),
      const Text(
          'Use this production cost to compare with your sale money below.',
          style: TextStyle(fontSize: 12, height: 1.5)),
      if (!breakdown.rawStockKnown)
        const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
                'Some older quantities were not recorded. Saved costs are kept; missing details are not guessed.')),
      if (estimated)
        const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Text(
                'Some station fees are estimates. Enter the total you paid for exact costs.')),
    ]);
  }

  Widget tierCard(ChainStep step, ChainEstimate? estimate, bool locked) => Card(
        color: const Color(0xFFFFFBF2),
        child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                    '${chain.outputTierName(step.tier)} ${products[chain.material]} · ${step.done ? (step.tier == chain.end && chain.soldQuantity == step.actualOutput ? 'Sold' : 'Refined') : 'Planned'}',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(
                    '${chain.outputPerCraft} ${chain.outputTierName(step.tier)} output = ${step.rawPerCraft} ${chain.rawTierName(step.tier)} raw + ${chain.lowerPerCraft} ${chain.lowerTierName(step.tier - 1)} refined, per cycle before returns.'),
                input('${chain.rawTierName(step.tier)} raw materials available',
                    step.rawAvailable, (v) => step.rawAvailable = v,
                    enabled: !locked,
                    help:
                        'Whole number of raw ${chain.rawTierName(step.tier)} resources available for this step, not silver. Expected output is limited by both this stock and the lower-tier refined items carried forward. Returns are reused in the estimate.'),
                pair(
                    input('${chain.rawTierName(step.tier)} raw price',
                        step.rawPrice, (v) => step.rawPrice = v,
                        enabled: !locked,
                        help:
                            'Silver per ${chain.rawTierName(step.tier)} raw resource. Include material purchase fees if applicable. Use the value of consumed resources even if you gathered them.'),
                    input('${chain.rawTierName(step.tier)} return rate (%)',
                        step.returnRate, (v) => step.returnRate = v,
                        enabled: !locked,
                        help: fieldHelp['Resource return rate (%)'])),
                ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Station settings'),
                    children: [
                      pair(
                          input(
                              '${chain.outputTierName(step.tier)} station fee / 100 nutrition',
                              step.stationRate,
                              (v) => step.stationRate = v,
                              enabled: !locked,
                              help: fieldHelp['Station fee / 100 nutrition']),
                          input(
                              '${chain.outputTierName(step.tier)} nutrition per craft',
                              step.nutrition,
                              (v) => step.nutrition = v,
                              enabled: !locked && step.stationRate > 0,
                              help: fieldHelp['Nutrition per craft'])),
                    ]),
                if (estimate != null && !step.done) ...[
                  detail('Expected output', amount(estimate.output)),
                  detail(
                      'Expected raw left over',
                      amount((step.rawAvailable - estimate.raw)
                          .clamp(0, double.infinity))),
                  detail('Expected raw consumed',
                      '${amount(estimate.raw)} ${chain.rawTierName(step.tier)} raw'),
                  detail(
                      step.tier == chain.start
                          ? 'Starting ingredient consumed'
                          : 'Carried from ${chain.lowerTierName(step.tier - 1)}',
                      '${amount(estimate.lower)} refined items'),
                  detail('Cost added at this tier',
                      '${amount(estimate.addedCost)} silver'),
                  detail('Cost per output, including lower tiers',
                      '${amount(estimate.unitCost, decimals: 2)} silver'),
                ],
                if (step.done) ...[
                  const Divider(),
                  detail(
                      'Actual output', amount(step.actualOutput!, decimals: 0)),
                  detail('Actual lower-tier consumed',
                      amount(step.actualLower!, decimals: 0)),
                  if (step.actualRaw != null)
                    detail('Actual raw consumed',
                        amount(step.actualRaw!, decimals: 0)),
                  if (step.actualStation != null)
                    detail('Station charge',
                        '${amount(step.actualStation!)} silver'),
                  detail('Actual added cost',
                      '${amount(step.actualAddedCost!)} silver'),
                  if (step.tier ==
                          chain.start +
                              chain.steps.where((s) => s.done).length -
                              1 &&
                      chain.soldQuantity == 0)
                    TextButton(
                        onPressed: () => update(() {
                              step.actualOutput = step.actualLower =
                                  step.actualAddedCost = null;
                              step.actualRaw = step.actualStation = null;
                              step.stationEstimated = null;
                            }),
                        child: const Text('Undo this record')),
                ] else ...[
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                      onPressed: step.tier == chain.start ||
                              chain.tiers[step.tier - 1]!.done
                          ? () => record(step, estimate)
                          : null,
                      child: Text(step.tier == chain.start ||
                              chain.tiers[step.tier - 1]!.done
                          ? 'Record refining'
                          : 'Record ${chain.outputTierName(step.tier - 1)} first')),
                ],
              ],
            )),
      );
}
