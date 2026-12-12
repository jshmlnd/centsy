import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/providers.dart';
import '../../theme.dart';
import '../widgets/motion.dart';
import 'alerts_step.dart';
import 'currency_step.dart';
import 'name_step.dart';
import 'wallet_picker.dart';
import 'welcome_step.dart';

enum OnboardingStep { welcome, name, currency, wallet, alerts }

/// First-run setup. Each answer is saved as it's given and the current step
/// is remembered, so a closed app resumes where the person left off.
class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  OnboardingStep? _step;
  int _dir = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = ref.read(dbProvider);
    final saved = await db.getSetting('onboardingStep');
    if (saved == null) {
      // Someone already using the app: keep their pesos.
      final existing =
          await db.getSetting('displayName') != null ||
          (await db.watchTxns().first).isNotEmpty;
      if (existing && await db.getSetting('currency') == null) {
        await db.setSetting('currency', 'PHP');
      }
    }
    if (!mounted) return;
    setState(
      () => _step = OnboardingStep.values.firstWhere(
        (s) => s.name == saved,
        orElse: () => OnboardingStep.welcome,
      ),
    );
  }

  /// [from] is the step whose button was pressed; a tap on a step that is
  /// already leaving is ignored.
  Future<void> _next(
    OnboardingStep from, [
    Future<void> Function()? save,
  ]) async {
    if (_busy || from != _step) return;
    _busy = true;
    try {
      final db = ref.read(dbProvider);
      await save?.call();
      if (from == OnboardingStep.values.last) {
        await db.setSetting('onboarded', 'yes');
        return;
      }
      final to = OnboardingStep.values[from.index + 1];
      await db.setSetting('onboardingStep', to.name);
      if (mounted) {
        setState(() {
          _step = to;
          _dir = 1;
        });
      }
    } finally {
      _busy = false;
    }
  }

  void _back(OnboardingStep from) {
    if (_busy || from != _step || from.index == 0) return;
    final to = OnboardingStep.values[from.index - 1];
    ref.read(dbProvider).setSetting('onboardingStep', to.name);
    setState(() {
      _step = to;
      _dir = -1;
    });
  }

  Widget _build(OnboardingStep s) {
    Future<void> next([Future<void> Function()? save]) => _next(s, save);
    void back() => _back(s);
    return switch (s) {
      OnboardingStep.welcome => WelcomeStep(onNext: next),
      OnboardingStep.name => NameStep(onNext: next, onBack: back),
      OnboardingStep.currency => CurrencyStep(onNext: next, onBack: back),
      OnboardingStep.wallet => WalletPicker(
        index: 3,
        onDone: next,
        onBack: back,
      ),
      OnboardingStep.alerts => AlertsStep(onDone: next, onBack: back),
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = _step;
    // Android back steps back through onboarding; on Welcome it leaves.
    return PopScope(
      canPop: s == null || s == OnboardingStep.welcome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && s != null) _back(s);
      },
      child: Scaffold(
        backgroundColor: kPaper,
        body: s == null
            ? null
            : ShiftSwitcher(
                direction: _dir,
                child: KeyedSubtree(
                  key: Key('step_${s.name}'),
                  child: _build(s),
                ),
              ),
      ),
    );
  }
}
