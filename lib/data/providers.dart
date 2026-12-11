import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'db.dart';

/// Overridden in tests with an in-memory database.
final dbProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});
