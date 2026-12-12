import 'db.dart';

/// (id, name, icon key, colour, type). Colours are the peso denomination palette. Ids are stable: Plan 2 merges devices by id.
const seedCategories = <(String, String, String, int, TxnType)>[
  ('food', 'Food & Dining', 'restaurant', 0xFFE4572E, TxnType.expense),
  ('groceries', 'Groceries', 'shopping_basket', 0xFF2E8B57, TxnType.expense),
  ('transport', 'Transport', 'directions_bus', 0xFF1F6FB2, TxnType.expense),
  ('bills', 'Bills & Utilities', 'receipt_long', 0xFFD4A017, TxnType.expense),
  ('load', 'Load & Internet', 'wifi', 0xFF1B8A8F, TxnType.expense),
  ('shopping', 'Shopping', 'shopping_bag', 0xFF6C4AB6, TxnType.expense),
  ('health', 'Health', 'local_hospital', 0xFFC0392B, TxnType.expense),
  ('education', 'Education', 'school', 0xFF8C5A2B, TxnType.expense),
  ('entertainment', 'Entertainment', 'movie', 0xFF6B7A2E, TxnType.expense),
  ('personal_care', 'Personal Care', 'spa', 0xFFA23B72, TxnType.expense),
  ('other_expense', 'Others', 'more_horiz', 0xFF5B6474, TxnType.expense),
  ('salary', 'Salary', 'payments', 0xFF2E8B57, TxnType.income),
  ('freelance', 'Freelance', 'laptop', 0xFF1F6FB2, TxnType.income),
  ('other_income', 'Others', 'more_horiz', 0xFF5B6474, TxnType.income),
];

/// Seed colours before the Salapi palette (schema 1), by category id.
const legacySeedColours = <String, int>{
  'food': 0xFFF97316,
  'groceries': 0xFF22C55E,
  'transport': 0xFF3B82F6,
  'bills': 0xFFEAB308,
  'load': 0xFF06B6D4,
  'shopping': 0xFFEC4899,
  'health': 0xFFEF4444,
  'education': 0xFF8B5CF6,
  'entertainment': 0xFFA855F7,
  'personal_care': 0xFF14B8A6,
  'other_expense': 0xFF64748B,
  'salary': 0xFF16A34A,
  'freelance': 0xFF0EA5E9,
  'other_income': 0xFF64748B,
};
