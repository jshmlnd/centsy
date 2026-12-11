import 'db.dart';

/// (id, name, icon key, colour, type). Ids are stable: Plan 2 merges devices by id.
const seedCategories = <(String, String, String, int, TxnType)>[
  ('food', 'Food & Dining', 'restaurant', 0xFFF97316, TxnType.expense),
  ('groceries', 'Groceries', 'shopping_basket', 0xFF22C55E, TxnType.expense),
  ('transport', 'Transport', 'directions_bus', 0xFF3B82F6, TxnType.expense),
  ('bills', 'Bills & Utilities', 'receipt_long', 0xFFEAB308, TxnType.expense),
  ('load', 'Load & Internet', 'wifi', 0xFF06B6D4, TxnType.expense),
  ('shopping', 'Shopping', 'shopping_bag', 0xFFEC4899, TxnType.expense),
  ('health', 'Health', 'local_hospital', 0xFFEF4444, TxnType.expense),
  ('education', 'Education', 'school', 0xFF8B5CF6, TxnType.expense),
  ('entertainment', 'Entertainment', 'movie', 0xFFA855F7, TxnType.expense),
  ('personal_care', 'Personal Care', 'spa', 0xFF14B8A6, TxnType.expense),
  ('other_expense', 'Others', 'more_horiz', 0xFF64748B, TxnType.expense),
  ('salary', 'Salary', 'payments', 0xFF16A34A, TxnType.income),
  ('freelance', 'Freelance', 'laptop', 0xFF0EA5E9, TxnType.income),
  ('other_income', 'Others', 'more_horiz', 0xFF64748B, TxnType.income),
];
