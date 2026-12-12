import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/currency.dart';
import '../domain/money.dart';
import 'seed.dart';

part 'db.g.dart';

enum TxnType { income, expense }

/// Sync fields (ownerId, updatedAt, deleted) exist now so Plan 2 needs no migration.
@DataClassName('Txn')
class Txns extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text().withDefault(const Constant('local'))();
  TextColumn get type => textEnum<TxnType>()();
  IntColumn get amountCentavos =>
      integer().check(const CustomExpression<bool>('amount_centavos > 0'))();
  TextColumn get categoryId => text()();
  TextColumn get title => text()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get receiptPath => text().nullable()();
  TextColumn get itemsJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TxnCategory')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get ownerId => text().withDefault(const Constant('local'))();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  IntColumn get colorValue => integer()();
  TextColumn get type => textEnum<TxnType>()();
  IntColumn get sortOrder => integer()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Budgets extends Table {
  /// '$month:${categoryId ?? 'all'}', month is 'default' or 'YYYY-MM'.
  TextColumn get id => text()();
  TextColumn get ownerId => text().withDefault(const Constant('local'))();
  TextColumn get month => text()();
  TextColumn get categoryId => text().nullable()();
  IntColumn get amountCentavos => integer()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class AlertLog extends Table {
  TextColumn get key => text()();

  @override
  Set<Column> get primaryKey => {key};
}

class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

(DateTime, DateTime) monthRange(String month) {
  final parts = month.split('-');
  final y = int.parse(parts[0]), m = int.parse(parts[1]);
  return (DateTime(y, m), DateTime(y, m + 1));
}

@DriftDatabase(tables: [Txns, Categories, Budgets, AlertLog, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);
  AppDatabase.open() : super(driftDatabase(name: 'expense_tracker'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      final now = DateTime.now();
      await batch((b) {
        for (final (i, (id, name, icon, color, type))
            in seedCategories.indexed) {
          b.insert(
            categories,
            CategoriesCompanion.insert(
              id: id,
              name: name,
              icon: icon,
              colorValue: color,
              type: type,
              sortOrder: i,
              updatedAt: now,
            ),
          );
        }
      });
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await recolourSeededCategories();
    },
  );

  /// Moves seeded categories still on their schema-1 colour to the current
  /// palette. Colours the person picked are left alone.
  Future<void> recolourSeededCategories() async {
    final now = DateTime.now();
    for (final (id, _, _, color, _) in seedCategories) {
      final old = legacySeedColours[id];
      if (old == null) continue;
      await (update(
        categories,
      )..where((c) => c.id.equals(id) & c.colorValue.equals(old))).write(
        CategoriesCompanion(colorValue: Value(color), updatedAt: Value(now)),
      );
    }
  }

  // Transactions

  Future<void> saveTxn(Txn t) =>
      into(txns).insertOnConflictUpdate(t.copyWith(updatedAt: DateTime.now()));

  Future<void> deleteTxn(String id) =>
      (update(txns)..where((t) => t.id.equals(id))).write(
        TxnsCompanion(
          deleted: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  Stream<List<Txn>> watchTxns({
    String? search,
    String? categoryId,
    TxnType? type,
    String? month,
  }) {
    final q = select(txns)..where((t) => t.deleted.equals(false));
    if (search != null && search.trim().isNotEmpty) {
      final like = '%${search.trim()}%';
      q.where((t) => t.title.like(like) | t.note.like(like));
    }
    if (categoryId != null) q.where((t) => t.categoryId.equals(categoryId));
    if (type != null) q.where((t) => t.type.equalsValue(type));
    if (month != null) {
      final (start, end) = monthRange(month);
      q.where(
        (t) =>
            t.occurredAt.isBiggerOrEqualValue(start) &
            t.occurredAt.isSmallerThanValue(end),
      );
    }
    q.orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    return q.watch();
  }

  Future<List<Txn>> txnsInMonth(String month) => watchTxns(month: month).first;

  static const _balanceSql =
      "SELECT COALESCE(SUM(CASE WHEN type = 'income' "
      'THEN amount_centavos ELSE -amount_centavos END), 0) AS b FROM txns WHERE deleted = 0';

  Stream<int> watchBalance() => customSelect(
    _balanceSql,
    readsFrom: {txns},
  ).watchSingle().map((r) => r.read<int>('b'));

  Future<int> balanceBefore(DateTime t) => customSelect(
    '$_balanceSql AND occurred_at < ?',
    variables: [Variable.withDateTime(t)],
    readsFrom: {txns},
  ).getSingle().then((r) => r.read<int>('b'));

  // Categories

  Stream<List<TxnCategory>> watchCategories({
    TxnType? type,
    bool includeArchived = false,
  }) {
    final q = select(categories)..where((c) => c.deleted.equals(false));
    if (type != null) q.where((c) => c.type.equalsValue(type));
    if (!includeArchived) q.where((c) => c.archived.equals(false));
    q.orderBy([(c) => OrderingTerm.asc(c.sortOrder)]);
    return q.watch();
  }

  Future<void> saveCategory(TxnCategory c) =>
      into(categories)
          .insertOnConflictUpdate(c.copyWith(updatedAt: DateTime.now()));

  Future<void> archiveCategory(String id) =>
      (update(categories)..where((c) => c.id.equals(id))).write(
        CategoriesCompanion(
          archived: const Value(true),
          updatedAt: Value(DateTime.now()),
        ),
      );

  // Budgets

  static String budgetId(String month, String? categoryId) =>
      '$month:${categoryId ?? 'all'}';

  Future<int?> _budget(String id) async {
    final row =
        await (select(budgets)
              ..where((b) => b.id.equals(id) & b.deleted.equals(false)))
            .getSingleOrNull();
    return row?.amountCentavos;
  }

  Future<int?> effectiveBudget(String month, {String? categoryId}) async =>
      await _budget(budgetId(month, categoryId)) ??
      await _budget(budgetId('default', categoryId));

  /// True when [month] has any one-month budget of its own.
  Future<bool> hasMonthBudgets(String month) async =>
      (await (select(budgets)
                ..where((b) => b.id.like('$month:%') & b.deleted.equals(false)))
              .get())
          .isNotEmpty;

  /// Emits whenever any budget changes.
  Stream<void> watchBudgetChanges() => select(budgets).watch();

  Future<void> setBudget({
    required String month,
    String? categoryId,
    required int? amountCentavos,
  }) async {
    final id = budgetId(month, categoryId);
    final now = DateTime.now();
    if (amountCentavos == null) {
      await (update(budgets)..where((b) => b.id.equals(id))).write(
        BudgetsCompanion(deleted: const Value(true), updatedAt: Value(now)),
      );
      return;
    }
    await into(budgets).insertOnConflictUpdate(
      BudgetsCompanion.insert(
        id: id,
        month: month,
        categoryId: Value(categoryId),
        amountCentavos: amountCentavos,
        updatedAt: now,
        deleted: const Value(false),
      ),
    );
  }

  // Alerts and settings

  Future<bool> markAlertSent(String key) => transaction(() async {
    final exists = await (select(
      alertLog,
    )..where((a) => a.key.equals(key))).getSingleOrNull();
    if (exists != null) return false;
    await into(alertLog).insert(AlertLogCompanion.insert(key: key));
    return true;
  });

  Future<String?> getSetting(String key) async => (await (select(
    settings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Stream<String?> watchSetting(String key) => (select(
    settings,
  )..where((s) => s.key.equals(key))).watchSingleOrNull().map((s) => s?.value);

  Future<void> setSetting(String key, String value) => into(settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  /// The only way the currency changes. Amounts are relabelled, not
  /// converted; between a currency with cents and one without, every stored
  /// amount is rescaled (cents rounded) and its row's updatedAt bumped.
  Future<void> changeCurrency(Currency to) => transaction(() async {
    final from = Currency.fromCode(await getSetting('currency'));
    if (from.decimals != to.decimals) {
      final now = DateTime.now();
      int scale(int v) => rescaleMinor(v, from: from, to: to);
      for (final t in await select(txns).get()) {
        await (update(txns)..where((r) => r.id.equals(t.id))).write(
          TxnsCompanion(
            amountCentavos: Value(scale(t.amountCentavos)),
            itemsJson: Value(_rescaleItems(t.itemsJson, scale)),
            updatedAt: Value(now),
          ),
        );
      }
      for (final b in await select(budgets).get()) {
        await (update(budgets)..where((r) => r.id.equals(b.id))).write(
          BudgetsCompanion(
            amountCentavos: Value(scale(b.amountCentavos)),
            updatedAt: Value(now),
          ),
        );
      }
    }
    // Filipino wording only in pesos; a name someone chose is left alone.
    final (old, next) = to == Currency.php
        ? ('Phone & Internet', 'Load & Internet')
        : ('Load & Internet', 'Phone & Internet');
    await (update(
      categories,
    )..where((c) => c.id.equals('load') & c.name.equals(old))).write(
      CategoriesCompanion(name: Value(next), updatedAt: Value(DateTime.now())),
    );
    await setSetting('currency', to.code);
  });

  static String? _rescaleItems(String? json, int Function(int) scale) {
    if (json == null) return null;
    final items = (jsonDecode(json) as List).cast<Map<String, dynamic>>();
    return jsonEncode([
      for (final i in items)
        {...i, 'amountCentavos': scale(i['amountCentavos'] as int)},
    ]);
  }
}
