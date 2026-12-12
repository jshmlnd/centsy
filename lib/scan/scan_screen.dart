import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../data/db.dart';
import '../data/providers.dart';
import '../domain/budget_alerts.dart';
import '../domain/currency.dart';
import '../domain/money.dart';
import '../platform/notifications.dart';
import '../theme.dart';
import '../ui/widgets/motion.dart';
import '../ui/edit_txn/edit_txn_screen.dart';
import '../ui/widgets/category_picker.dart';
import '../ui/widgets/text_dialog.dart';
import 'added_confirmation.dart';
import 'ocr.dart';
import 'photo_picker.dart';
import 'receipt_parser.dart';
import 'receipt_store.dart';
import 'receipt_view.dart';
import 'scan_result_card.dart';
import '../ui/widgets/currency_scope.dart';

enum _Stage { start, reading, result, added }

const _revealTime = Duration(milliseconds: 600);

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen>
    with SingleTickerProviderStateMixin {
  late final _scanLine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  _Stage _stage = _Stage.start;
  String _status = '';
  String? _photo;
  List<String> _lines = const [];
  bool _revealing = false;

  // Editable result.
  String? _merchant;
  DateTime? _date;
  int? _total;
  List<ReceiptItem> _items = const [];
  String? _categoryId;
  bool _unreadable = false;
  bool _saving = false;
  Txn? _saved;

  @override
  void dispose() {
    _scanLine.dispose();
    super.dispose();
  }

  Future<void> _pick(PhotoSource source) async {
    final String? path;
    try {
      path = await ref.read(photoPickerProvider).pick(source);
    } on PlatformException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.code == 'camera_access_denied'
                ? 'Camera access is off. You can upload a photo instead.'
                : "Couldn't open the photo. Please try again.",
          ),
        ),
      );
      return;
    }
    if (path != null) await _read(photo: path);
  }

  Future<void> _sample() async {
    final text = await rootBundle.loadString(
      'assets/sample_receipt.txt',
      cache: false,
    );
    await _read(
      lines: const LineSplitter()
          .convert(text)
          .where((l) => l.trim().isNotEmpty)
          .toList(),
    );
  }

  /// Stages shown here are the real work: reading text, then parsing.
  Future<void> _read({String? photo, List<String>? lines}) async {
    setState(() {
      _photo = photo;
      _lines = lines ?? const [];
      _stage = _Stage.reading;
      _status = 'Reading text…';
      _revealing = false;
    });
    // With animations removed the reading line holds still mid-frame.
    motionOff(context)
        ? _scanLine.value = 0.5
        : _scanLine.repeat(reverse: true);
    if (lines == null) {
      try {
        lines = await ref.read(textReaderProvider).read(photo!);
      } catch (_) {
        lines = const [];
      }
    }
    if (!mounted) return;
    setState(() {
      _lines = lines!;
      _status = 'Finding the total…';
    });
    final parsed = parseReceipt(lines);
    // The parser reads centavo-style amounts; yen and Taiwan dollars have none.
    final currency = CurrencyScope.read(context);
    int toLocal(int v) => rescaleMinor(v, from: Currency.php, to: currency);
    setState(() {
      _revealing = true;
      _status = lines!.isEmpty ? 'No text found' : '${lines.length} lines read';
    });
    await Future<void>.delayed(_revealTime);
    if (!mounted) return;
    _scanLine.stop();
    setState(() {
      _merchant = parsed.merchant;
      _date = parsed.date;
      _total = parsed.totalCentavos == null
          ? null
          : toLocal(parsed.totalCentavos!);
      _items = [
        for (final i in parsed.items)
          ReceiptItem(i.name, toLocal(i.amountCentavos)),
      ];
      _categoryId = parsed.categoryId;
      _unreadable =
          lines!.isEmpty ||
          (parsed.totalCentavos == null && parsed.merchant == null);
      _stage = _Stage.result;
    });
  }

  Future<void> _editMerchant() async {
    final v = await askText(context, 'Merchant', _merchant);
    if (v == null) return;
    setState(() => _merchant = v.trim().isEmpty ? null : v.trim());
  }

  Future<void> _editTotal() async {
    final v = await askText(
      context,
      'Total',
      _total == null ? null : inputFromMinor(_total!, context.currency),
      money: true,
    );
    if (v != null) setState(() => _total = parseMoney(v, context.currency));
  }

  Future<void> _editDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(2000),
      lastDate: now.add(const Duration(days: 1)),
    );
    if (d == null) return;
    setState(
      () => _date = DateTime(
        d.year,
        d.month,
        d.day,
        _date?.hour ?? 12,
        _date?.minute ?? 0,
      ),
    );
  }

  Future<void> _editCategory() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(20),
        child: CategoryPicker(
          type: TxnType.expense,
          selectedId: _categoryId,
          onSelected: (id) => Navigator.pop(c, id),
        ),
      ),
    );
    if (id != null) setState(() => _categoryId = id);
  }

  void _showItems() {
    if (_items.isEmpty) return;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(12),
        children: [
          for (final i in _items)
            ListTile(
              title: Text(i.name),
              trailing: Text(context.money(i.amountCentavos)),
            ),
        ],
      ),
    );
  }

  void _editAll() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => EditTxnScreen(
        prefill: ParsedReceipt(
          merchant: _merchant,
          date: _date,
          totalCentavos: _total,
          items: _items,
          categoryId: _categoryId,
        ),
        receiptPath: _photo,
      ),
    ),
  );

  Future<void> _save() async {
    setState(() => _saving = true);
    final db = ref.read(dbProvider);
    final cats = ref.read(categoryMapProvider).value ?? const {};
    final now = DateTime.now();
    final id = const Uuid().v4();
    String? receipt;
    if (_photo != null) {
      try {
        receipt = await ref.read(receiptStoreProvider).keep(_photo!, id);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Couldn't keep the photo, but the expense was saved.",
              ),
            ),
          );
        }
      }
    }
    final txn = Txn(
      id: id,
      ownerId: 'local',
      type: TxnType.expense,
      amountCentavos: _total!,
      categoryId: _categoryId!,
      title: _merchant ?? cats[_categoryId]?.name ?? 'Receipt',
      occurredAt: _date ?? now,
      receiptPath: receipt,
      itemsJson: _items.isEmpty
          ? null
          : jsonEncode([for (final i in _items) i.toJson()]),
      createdAt: now,
      updatedAt: now,
      deleted: false,
    );
    try {
      await db.saveTxn(txn);
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Couldn't save. Please try again.")),
        );
      }
      return;
    }
    if (monthKey(txn.occurredAt) == monthKey(now)) {
      await checkBudgetAlerts(
        db,
        ref.read(alertNotifierProvider),
        month: monthKey(now),
        categoryId: txn.categoryId,
        addedCentavos: txn.amountCentavos,
      );
    }
    if (mounted) {
      setState(() {
        _saved = txn;
        _stage = _Stage.added;
      });
    }
  }

  Widget _preview({double scale = 1}) {
    final photo = _photo;
    final child = photo != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              File(photo),
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const SizedBox(
                width: 240,
                height: 300,
                child: Icon(
                  Icons.image_not_supported_outlined,
                  color: kPaperMuted,
                  size: 48,
                ),
              ),
            ),
          )
        : _revealing
        ? TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: _lines.length.toDouble()),
            duration: motionOff(context) ? Duration.zero : _revealTime,
            builder: (_, v, _) =>
                ReceiptView(lines: _lines, highlighted: v.round()),
          )
        : ReceiptView(lines: _lines);
    return Transform.scale(
      scale: scale,
      child: FittedBox(child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoryMapProvider).value ?? const {};
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        decoration: const BoxDecoration(color: kInk),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: kPaper,
            title: const Text('Scan receipt'),
          ),
          body: AnimatedSwitcher(
            duration: motionOff(context)
                ? Duration.zero
                : const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey(_stage),
              child: switch (_stage) {
                _Stage.start => _start(),
                _Stage.reading => _reading(),
                _Stage.result => _result(cats),
                _Stage.added => AddedConfirmation(txn: _saved!),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _start() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: ScanFrame(
                child: const SizedBox(
                  width: 240,
                  height: 300,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        color: kPaper,
                        size: 40,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Scan a receipt',
                        style: TextStyle(
                          color: kPaper,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        "We'll pick out the shop, date, items and total for you.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: kPaperMuted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (context.currency.decimals == 0) ...[
            const Text(
              "Receipts in Japanese or Chinese can't be read yet. You can still type amounts in.",
              textAlign: TextAlign.center,
              style: TextStyle(color: kPaperMuted, fontSize: 13),
            ),
            const SizedBox(height: 16),
          ],
          _GlassButton(
            icon: Icons.upload_outlined,
            label: 'Upload receipt',
            onTap: () => _pick(PhotoSource.gallery),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _GlassButton(
                  icon: Icons.photo_camera_outlined,
                  label: 'Take photo',
                  onTap: () => _pick(PhotoSource.camera),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _GlassButton(
                  icon: Icons.auto_awesome_outlined,
                  label: 'Try a sample',
                  onTap: _sample,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reading() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: kPaper.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(_status, style: const TextStyle(color: kPaper)),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ScanFrame(
                child: Stack(
                  children: [
                    _preview(),
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _scanLine,
                        builder: (_, _) => Align(
                          alignment: Alignment(0, _scanLine.value * 2 - 1),
                          child: Container(height: 3, color: kBlue),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _result(Map<String, TxnCategory> cats) {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _preview(scale: 0.9),
            ),
          ),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 1, end: 0),
          duration: motionOff(context) ? Duration.zero : kMotion,
          curve: kMotionCurve,
          builder: (_, v, child) =>
              FractionalTranslation(translation: Offset(0, v), child: child),
          child: ScanResultCard(
            merchant: _merchant,
            date: _date,
            items: _items,
            category: cats[_categoryId],
            total: _total,
            unreadable: _unreadable,
            onEditMerchant: _editMerchant,
            onEditDate: _editDate,
            onShowItems: _showItems,
            onEditCategory: _editCategory,
            onEditTotal: _editTotal,
            onEditAll: _editAll,
            onSave: _saving || _total == null || _categoryId == null
                ? null
                : _save,
          ),
        ),
      ],
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kPaper.withValues(alpha: 0.16),
      shape: const StadiumBorder(side: BorderSide(color: kPaperFaint)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: kPaper, size: 20),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: kPaper,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
