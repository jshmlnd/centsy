import 'package:drift/native.dart';
import 'package:expense_tracker/data/db.dart';
import 'package:uuid/uuid.dart';

export 'package:expense_tracker/data/db.dart';

AppDatabase memoryDb() => AppDatabase(NativeDatabase.memory());

Txn makeTxn({
  String? id,
  TxnType type = TxnType.expense,
  required int amount,
  String categoryId = 'food',
  String title = 'Test',
  String? note,
  DateTime? at,
  String? itemsJson,
  String? receiptPath,
}) {
  final now = DateTime.now();
  return Txn(
    id: id ?? const Uuid().v4(),
    ownerId: 'local',
    type: type,
    amountCentavos: amount,
    categoryId: categoryId,
    title: title,
    note: note,
    occurredAt: at ?? now,
    receiptPath: receiptPath,
    itemsJson: itemsJson,
    createdAt: now,
    updatedAt: now,
    deleted: false,
  );
}
