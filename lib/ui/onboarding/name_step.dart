import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import 'step_scaffold.dart';

class NameStep extends ConsumerStatefulWidget {
  const NameStep({super.key, required this.onNext, required this.onBack});
  final StepNext onNext;
  final VoidCallback onBack;

  @override
  ConsumerState<NameStep> createState() => _NameStepState();
}

class _NameStepState extends ConsumerState<NameStep> {
  final _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
    ref.read(dbProvider).getSetting('displayName').then((v) {
      if (mounted && v != null && _name.text.isEmpty) _name.text = v;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    return StepScaffold(
      index: 1,
      title: 'What should we call you?',
      body: TextField(
        key: const Key('name_field'),
        controller: _name,
        maxLength: 30,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Your name'),
      ),
      primaryLabel: 'Continue',
      onBack: widget.onBack,
      onPrimary: name.isEmpty
          ? null
          : () => widget.onNext(
              () => ref.read(dbProvider).setSetting('displayName', name),
            ),
    );
  }
}
