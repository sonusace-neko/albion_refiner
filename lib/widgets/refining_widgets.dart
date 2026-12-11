part of '../main.dart';

class _Stat extends StatelessWidget {
  final String title, value;
  const _Stat({required this.title, required this.value});
  @override
  Widget build(BuildContext context) => Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
          color: const Color(0xFFEDE0C3),
          border: const Border(
              left: BorderSide(color: Color(0xFFA77B39), width: 3),
              top: BorderSide(color: Color(0xFFD0B98F)),
              right: BorderSide(color: Color(0xFFD0B98F)),
              bottom: BorderSide(color: Color(0xFFD0B98F)))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(color: Color(0xFF6E5940), fontSize: 12)),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontFamily: 'ForgeSerif',
                fontWeight: FontWeight.w700,
                fontSize: 21))
      ]));
}

class _ProfitStat extends StatelessWidget {
  final String title, pendingMessage;
  final double? amount;
  const _ProfitStat(
      {required this.title,
      required this.amount,
      required this.pendingMessage});

  @override
  Widget build(BuildContext context) {
    final value = amount;
    final rounded =
        value != null && value.isFinite ? (value * 100).round() / 100 : null;
    final positive = rounded != null && rounded > 0;
    final negative = rounded != null && rounded < 0;
    final color = rounded == null
        ? const Color(0xFF6E5940)
        : positive
            ? const Color(0xFF24613B)
            : negative
                ? const Color(0xFF9F2824)
                : const Color(0xFF79551B);
    final background = rounded == null
        ? const Color(0xFFEDE0C3)
        : positive
            ? const Color(0xFFE8F0E4)
            : negative
                ? const Color(0xFFFBE9E2)
                : const Color(0xFFF4E8C9);
    final status = rounded == null
        ? pendingMessage
        : positive
            ? 'Profit'
            : negative
                ? 'Loss'
                : 'Break-even · No profit';
    final text = rounded == null
        ? '—'
        : '${positive ? '+' : negative ? '−' : ''}${reportNumber(rounded.abs(), decimals: 2)} silver';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: background,
          border: Border.all(color: color.withValues(alpha: 0.5)),
          borderRadius: BorderRadius.circular(3)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title,
            style: const TextStyle(
                color: Color(0xFF6E5940), fontSize: 12, height: 1.4)),
        const SizedBox(height: 8),
        Text(text,
            style: TextStyle(
                fontFamily: 'ForgeSerif',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: color)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(
              rounded == null
                  ? Icons.hourglass_empty
                  : positive
                      ? Icons.trending_up
                      : negative
                          ? Icons.trending_down
                          : Icons.horizontal_rule,
              size: 18,
              color: color),
          const SizedBox(width: 7),
          Expanded(
              child: Text(status,
                  style: TextStyle(
                      color: color,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      height: 1.4))),
        ]),
      ]),
    );
  }
}

/// Hover, long-press, tap or keyboard-activate the help button.
class _FieldHelp extends StatefulWidget {
  final String label;
  final String? help;
  const _FieldHelp({required this.label, this.help});

  @override
  State<_FieldHelp> createState() => _FieldHelpState();
}

class _FieldHelpState extends State<_FieldHelp> {
  final tooltipKey = GlobalKey<TooltipState>();

  @override
  Widget build(BuildContext context) => Tooltip(
        key: tooltipKey,
        message: widget.help ?? fieldHelp[widget.label]!,
        constraints: BoxConstraints(
          maxWidth: (MediaQuery.sizeOf(context).width - 32).clamp(0.0, 360.0),
        ),
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.all(16),
        waitDuration: const Duration(milliseconds: 300),
        showDuration: const Duration(seconds: 15),
        textStyle: const TextStyle(
            color: Color(0xFFFFFBF2), fontSize: 13, height: 1.5),
        decoration: BoxDecoration(
          color: const Color(0xFF352A21),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Builder(
          builder: (context) => IconButton(
            key: ValueKey('help-${widget.label}'),
            onPressed: () => tooltipKey.currentState?.ensureTooltipVisible(),
            style: IconButton.styleFrom(
              foregroundColor: const Color(0xFF80643E),
              minimumSize: const Size(48, 48),
            ),
            icon: Icon(Icons.help_outline,
                size: 18, semanticLabel: 'Help for ${widget.label}'),
          ),
        ),
      );
}

class _NumberField extends StatefulWidget {
  final String label;
  final double value;
  final String? help;
  final bool enabled;
  final ValueChanged<double> onChanged;
  const _NumberField(
      {super.key,
      required this.label,
      required this.value,
      required this.onChanged,
      this.help,
      this.enabled = true});
  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState extends State<_NumberField> {
  late final TextEditingController controller;
  String format(double n) =>
      n == n.roundToDouble() ? n.toInt().toString() : n.toString();
  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: format(widget.value));
  }

  @override
  void didUpdateWidget(covariant _NumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value &&
        double.tryParse(controller.text) != widget.value &&
        !(controller.text.isEmpty && widget.value == 0)) {
      controller.text = format(widget.value);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(widget.label,
                style: const TextStyle(fontSize: 12, color: Color(0xFF6E5940))),
          ),
          _FieldHelp(label: widget.label, help: widget.help),
        ]),
        const SizedBox(height: 8),
        TextField(
            controller: controller,
            enabled: widget.enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              TextInputFormatter.withFunction((oldValue, newValue) =>
                  RegExp(r'^\d*\.?\d*$').hasMatch(newValue.text)
                      ? newValue
                      : oldValue)
            ],
            onChanged: (text) {
              final n = double.tryParse(text);
              if (text.isEmpty || text == '.') {
                widget.onChanged(0);
              } else if (n != null && n.isFinite) {
                widget.onChanged(n);
              }
            }),
      ]);
}
