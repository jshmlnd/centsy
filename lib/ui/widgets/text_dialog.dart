import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import 'currency_scope.dart';

/// Asks for one line of text; null when cancelled. [money] checks it is a valid amount.
Future<String?> askText(
  BuildContext context,
  String title,
  String? initial, {
  bool money = false,
}) => showDialog<String>(
  context: context,
  builder: (_) => TextDialog(title: title, initial: initial, money: money),
);

class TextDialog extends StatefulWidget {
  const TextDialog({
    super.key,
    required this.title,
    required this.initial,
    required this.money,
  });
  final String title;
  final String? initial;
  final bool money;

  @override
  State<TextDialog> createState() => TextDialogState();
}

class TextDialogState extends State<TextDialog> {
  late final _c = TextEditingController(text: widget.initial ?? '');

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final invalid =
        widget.money &&
        _c.text.trim().isNotEmpty &&
        parseMoney(_c.text, context.currency) == null;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const Key('edit_value'),
        controller: _c,
        autofocus: true,
        keyboardType: widget.money
            ? TextInputType.numberWithOptions(
                decimal: context.currency.decimals > 0,
              )
            : TextInputType.text,
        decoration: InputDecoration(
          prefixText: widget.money ? '${context.currency.symbol} ' : null,
          errorText: invalid ? moneyError(context.currency) : null,
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: invalid ? null : () => Navigator.pop(context, _c.text),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
