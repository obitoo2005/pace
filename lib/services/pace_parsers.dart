import 'package:intl/intl.dart';

import '../models/models.dart';

/// Pure-Dart safe arithmetic evaluator for the inline math keypad.
/// Supports `+`, `-`, `×` / `*`, `÷` / `/`, decimals, and trailing operators.
class MathExpressionEvaluator {
  MathExpressionEvaluator._();

  static bool hasOperator(String expr) {
    final trimmed = expr.trim();
    if (trimmed.isEmpty) return false;
    return RegExp(r'[+\-×*÷/]').hasMatch(trimmed);
  }

  static double? evaluate(String raw) {
    var s = raw
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll(' ', '')
        .replaceAll(',', '');
    if (s.isEmpty) return null;

    // Trim trailing operator while user is mid-expression.
    while (s.isNotEmpty && RegExp(r'[+\-*/.]$').hasMatch(s)) {
      s = s.substring(0, s.length - 1);
    }
    if (s.isEmpty) return null;

    try {
      final parser = _ExprParser(s);
      final value = parser.parseExpression();
      if (!value.isFinite) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  static String formatResult(double value) {
    if ((value - value.roundToDouble()).abs() < 0.005) {
      return value.round().toString();
    }
    return value.toStringAsFixed(2);
  }
}

class _ExprParser {
  _ExprParser(this.input);

  final String input;
  int pos = 0;

  double parseExpression() {
    var left = parseTerm();
    while (pos < input.length) {
      final ch = input[pos];
      if (ch == '+') {
        pos++;
        left += parseTerm();
      } else if (ch == '-') {
        pos++;
        left -= parseTerm();
      } else {
        break;
      }
    }
    return left;
  }

  double parseTerm() {
    var left = parseFactor();
    while (pos < input.length) {
      final ch = input[pos];
      if (ch == '*') {
        pos++;
        left *= parseFactor();
      } else if (ch == '/') {
        pos++;
        final right = parseFactor();
        if (right == 0) throw const FormatException('Division by zero');
        left /= right;
      } else {
        break;
      }
    }
    return left;
  }

  double parseFactor() {
    if (pos < input.length && input[pos] == '-') {
      pos++;
      return -parseFactor();
    }
    if (pos < input.length && input[pos] == '+') {
      pos++;
      return parseFactor();
    }
    if (pos < input.length && input[pos] == '(') {
      pos++;
      final val = parseExpression();
      if (pos < input.length && input[pos] == ')') pos++;
      return val;
    }
    final start = pos;
    while (pos < input.length &&
        (input.codeUnitAt(pos) >= 48 && input.codeUnitAt(pos) <= 57 ||
            input[pos] == '.')) {
      pos++;
    }
    if (start == pos) throw const FormatException('Expected number');
    return double.parse(input.substring(start, pos));
  }
}

class ParsedQuickExpense {
  const ParsedQuickExpense({
    required this.amount,
    required this.title,
    required this.isIncome,
    required this.categoryId,
    required this.date,
    required this.isReimbursable,
  });

  final double amount;
  final String title;
  final bool isIncome;
  final String? categoryId;
  final DateTime date;
  final bool isReimbursable;
}

/// 0ms offline parser for natural-language quick entries like:
/// `"14.50 uber yesterday #pending"` or `"spent 6.50 on blue bottle coffee"`.
class NaturalExpenseParser {
  NaturalExpenseParser._();

  static const _keywordCategories = <String, List<String>>{
    'groceries': ['grocery', 'groceries', 'whole foods', 'trader joe', 'aldi', 'walmart', 'market', 'supermarket', 'milk', 'bread', 'produce', 'fruit'],
    'dining': ['coffee', 'cafe', 'starbucks', 'blue bottle', 'lunch', 'dinner', 'breakfast', 'pizza', 'burger', 'sushi', 'food', 'restaurant', 'tea', 'cortado', 'latte', 'takeout', 'uber eats', 'doordash'],
    'transport': ['uber', 'lyft', 'taxi', 'cab', 'metro', 'subway', 'bus', 'train', 'fuel', 'gas', 'shell', 'parking', 'toll', 'careem', 'indrive', 'ride'],
    'bills': ['rent', 'electric', 'electricity', 'water', 'gas bill', 'internet', 'wifi', 'phone', 'mobile', 'insurance', 'utility', 'utilities', 'netflix', 'spotify', 'icloud', 'subscription'],
    'shopping': ['amazon', 'target', 'clothes', 'shirt', 'shoes', 'mall', 'shopping', 'apple', 'book', 'gift', 'ikea'],
    'health': ['pharmacy', 'doctor', 'hospital', 'medicine', 'dental', 'clinic', 'gym', 'fitness', 'workout'],
    'travel': ['flight', 'hotel', 'airbnb', 'airport', 'trip', 'booking', 'visa'],
    'fun': ['movie', 'cinema', 'game', 'concert', 'bar', 'party', 'fun', 'steam'],
  };

  static ParsedQuickExpense? parse(
    String raw, {
    required List<BudgetCategory> categories,
    required List<TransactionItem> history,
    required DateTime now,
  }) {
    final input = raw.trim();
    if (input.isEmpty) return null;

    var working = input;
    final lower = working.toLowerCase();

    // Detect flags (#pending, #work, #split, #reimbursable)
    final isReimbursable = RegExp(r'#(pending|work|split|iou|reimb\w*)', caseSensitive: false)
        .hasMatch(working);
    working = working.replaceAll(RegExp(r'#\w+'), ' ');

    // Detect income
    final isIncome = RegExp(
      r'(^|\s)(\+|salary|received|income|refund|earned|bonus|credited|paycheck)\b',
      caseSensitive: false,
    ).hasMatch(lower);

    // Detect relative date
    var date = now;
    if (RegExp(r'\byesterday\b', caseSensitive: false).hasMatch(working)) {
      date = now.subtract(const Duration(days: 1));
      working = working.replaceAll(RegExp(r'\byesterday\b', caseSensitive: false), ' ');
    } else if (RegExp(r'\btoday\b', caseSensitive: false).hasMatch(working)) {
      working = working.replaceAll(RegExp(r'\btoday\b', caseSensitive: false), ' ');
    } else {
      final daysAgoMatch = RegExp(r'\b(\d+)\s+days?\s+ago\b', caseSensitive: false).firstMatch(working);
      if (daysAgoMatch != null) {
        final days = int.tryParse(daysAgoMatch.group(1)!) ?? 0;
        if (days >= 0 && days <= 365) {
          date = now.subtract(Duration(days: days));
        }
        working = working.replaceFirst(daysAgoMatch.group(0)!, ' ');
      }
    }

    // Extract amount (supports optional currency symbols/codes)
    final amtRegex = RegExp(
      r'(?:(?:USD|EUR|GBP|PKR|INR|AED|SAR|CAD|AUD|JPY|CHF|Rs\.?|[\$€£¥₹+])\s*)?([0-9][0-9,]*(?:\.[0-9]{1,2})?)(?:\s*(?:USD|EUR|GBP|PKR|INR|AED|SAR|CAD|AUD|JPY|CHF|rs|bucks|dollars?))?',
      caseSensitive: false,
    );
    final amtMatch = amtRegex.firstMatch(working);
    if (amtMatch == null) return null;

    final amount = double.tryParse(amtMatch.group(1)!.replaceAll(',', ''));
    if (amount == null || amount <= 0) return null;

    working = working.replaceFirst(amtMatch.group(0)!, ' ');

    // Strip filler words for crisp merchant title
    working = working
        .replaceAll(
          RegExp(r'\b(spent|paid|bought|for|on|at|to|from|in|got|received|earned|logged|add)\b',
              caseSensitive: false),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^[ ,.\-:]+|[ ,.\-:]+$'), '');

    final categoryId = isIncome
        ? null
        : guessCategoryId(
            working.isNotEmpty ? working : input,
            categories: categories,
            history: history,
          );

    final fallback = isIncome
        ? 'Income'
        : (categories
                .where((c) => c.id == categoryId)
                .map((c) => c.name)
                .firstOrNull ??
            'Expense');
    final title = working.isNotEmpty
        ? '${working[0].toUpperCase()}${working.substring(1)}'
        : fallback;

    return ParsedQuickExpense(
      amount: amount,
      title: title,
      isIncome: isIncome,
      categoryId: categoryId,
      date: date,
      isReimbursable: isIncome ? false : isReimbursable,
    );
  }

  /// Guesses the best matching category ID using past history first,
  /// then direct category name match, then built-in merchant keywords.
  static String? guessCategoryId(
    String text, {
    required List<BudgetCategory> categories,
    required List<TransactionItem> history,
  }) {
    if (categories.isEmpty) return null;
    final lower = text.toLowerCase();

    // 1. Exact/substring match in user's own history
    for (final tx in history) {
      if (tx.isIncome || tx.categoryId == null) continue;
      final tLower = tx.title.toLowerCase();
      if (tLower.length >= 3 &&
          (lower.contains(tLower) || tLower.contains(lower))) {
        if (categories.any((c) => c.id == tx.categoryId)) {
          return tx.categoryId;
        }
      }
    }

    // 2. Direct category name match
    for (final cat in categories) {
      final cLower = cat.name.toLowerCase();
      final parts = cLower.split(RegExp(r'[\s&/]+'));
      if (parts.any((p) => p.length >= 3 && lower.contains(p))) {
        return cat.id;
      }
    }

    // 3. Built-in merchant keyword match
    for (final entry in _keywordCategories.entries) {
      if (entry.value.any((kw) => lower.contains(kw))) {
        final match = categories.firstWhere(
          (c) =>
              c.iconKey.toLowerCase() == entry.key ||
              c.name.toLowerCase().contains(entry.key),
          orElse: () => categories.first,
        );
        if (match.iconKey.toLowerCase() == entry.key ||
            match.name.toLowerCase().contains(entry.key)) {
          return match.id;
        }
      }
    }

    return categories.first.id;
  }
}

class ParsedReceipt {
  const ParsedReceipt({
    this.amount,
    this.title,
    this.date,
    this.categoryId,
  });

  final double? amount;
  final String? title;
  final DateTime? date;
  final String? categoryId;
}

/// Parses raw on-device ML Kit OCR text from paper receipts & screenshots.
class ReceiptParser {
  ReceiptParser._();

  static final _totalLineRegex = RegExp(
    r'(grand\s*total|amount\s*due|balance\s*due|total\s*due|total\s*paid|net\s*total|\btotal\b|\bpaid\b|\bcharged\b)',
    caseSensitive: false,
  );

  static final _excludeTotalRegex = RegExp(
    r'(sub\s*total|subtotal|tax\s*total|items|savings|discount|change|tender)',
    caseSensitive: false,
  );

  static final _amountRegex =
      RegExp(r'([0-9][0-9,]*(?:\.[0-9]{2}))');

  static final _looseAmountRegex =
      RegExp(r'(?:[\$€£¥₹]|Rs\.?|PKR|USD|EUR|GBP)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)', caseSensitive: false);

  static ParsedReceipt parse(
    String rawText, {
    required List<BudgetCategory> categories,
    required List<TransactionItem> history,
  }) {
    final lines = rawText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    if (lines.isEmpty) return const ParsedReceipt();

    // 1. Merchant title: top-most alpha line that isn't a receipt boilerplate word
    String? title;
    for (final line in lines.take(6)) {
      if (line.length < 3 || line.length > 42) continue;
      final lower = line.toLowerCase();
      if (RegExp(r'^(receipt|invoice|tax|order|welcome|thank|date|time|tel|phone|www\.|http|\d+$)')
          .hasMatch(lower)) {
        continue;
      }
      if (RegExp(r'[a-zA-Z]{2,}').hasMatch(line)) {
        title = line;
        break;
      }
    }

    // 2. Total amount: prioritize TOTAL lines, fallback to largest decimal amount
    double? totalAmount;
    for (var i = lines.length - 1; i >= 0; i--) {
      final line = lines[i];
      if (_totalLineRegex.hasMatch(line) && !_excludeTotalRegex.hasMatch(line)) {
        final match = _amountRegex.allMatches(line).lastOrNull ??
            _looseAmountRegex.allMatches(line).lastOrNull;
        if (match != null) {
          final parsed = double.tryParse(match.group(1)!.replaceAll(',', ''));
          if (parsed != null && parsed > 0 && parsed < 10000000) {
            totalAmount = parsed;
            break;
          }
        } else if (i + 1 < lines.length) {
          // Sometimes total label is on one line and the number is on the next
          final nextMatch = _amountRegex.firstMatch(lines[i + 1]) ??
              _looseAmountRegex.firstMatch(lines[i + 1]);
          if (nextMatch != null) {
            final parsed =
                double.tryParse(nextMatch.group(1)!.replaceAll(',', ''));
            if (parsed != null && parsed > 0 && parsed < 10000000) {
              totalAmount = parsed;
              break;
            }
          }
        }
      }
    }

    if (totalAmount == null) {
      double maxVal = 0;
      for (final line in lines) {
        for (final m in _amountRegex.allMatches(line)) {
          final v = double.tryParse(m.group(1)!.replaceAll(',', '')) ?? 0;
          if (v > maxVal && v < 1000000) maxVal = v;
        }
      }
      if (maxVal > 0) totalAmount = maxVal;
    }

    // 3. Date extraction
    DateTime? date = _extractDate(rawText);

    // 4. Category guess
    final catId = NaturalExpenseParser.guessCategoryId(
      title ?? rawText.takeFirst(120),
      categories: categories,
      history: history,
    );

    return ParsedReceipt(
      amount: totalAmount,
      title: title,
      date: date,
      categoryId: catId,
    );
  }

  static DateTime? _extractDate(String raw) {
    // ISO: 2026-12-28
    final iso = RegExp(r'\b(20\d{2})[-/](\d{1,2})[-/](\d{1,2})\b').firstMatch(raw);
    if (iso != null) {
      final y = int.parse(iso.group(1)!);
      final m = int.parse(iso.group(2)!);
      final d = int.parse(iso.group(3)!);
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) return DateTime(y, m, d, 12);
    }

    // Slash: 12/28/2026 or 28/12/2026
    final slash = RegExp(r'\b(\d{1,2})[-/](\d{1,2})[-/](20\d{2})\b').firstMatch(raw);
    if (slash != null) {
      final a = int.parse(slash.group(1)!);
      final b = int.parse(slash.group(2)!);
      final y = int.parse(slash.group(3)!);
      final m = a > 12 ? b : a;
      final d = a > 12 ? a : b;
      if (m >= 1 && m <= 12 && d >= 1 && d <= 31) return DateTime(y, m, d, 12);
    }

    // Month name: Dec 28, 2026
    final named = RegExp(r'\b(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]*\s+(\d{1,2}),?\s*(20\d{2})\b',
            caseSensitive: false)
        .firstMatch(raw);
    if (named != null) {
      try {
        final str =
            '${named.group(1)!.substring(0, 3)} ${named.group(2)} ${named.group(3)}';
        return DateFormat('MMM d yyyy').parse(str);
      } catch (_) {}
    }

    return null;
  }
}

extension on String {
  String takeFirst(int n) => length <= n ? this : substring(0, n);
}

/// Extracts individual priced line items from OCR / pasted receipt text,
/// skipping summary lines like Subtotal, Tax, Tip, Total, Balance, Change.
class ReceiptLineItemParser {
  ReceiptLineItemParser._();

  static final _ignoreLine = RegExp(
    r'^(sub\s*total|subtotal|total|grand\s*total|tax|vat|gst|hst|change|cash|card|visa|mastercard|debit|credit|balance|amount\s*due|tip|gratuity|discount)\b',
    caseSensitive: false,
  );

  static final _linePriceRegex = RegExp(
    r'^(.*?)\s+[\$€£₹]?\s*(\d{1,5}(?:[.,]\d{2}))\s*[A-Za-z]?$',
  );

  static List<ReceiptLineItem> parseLines(
    String rawText, {
    required List<BudgetCategory> categories,
    required List<TransactionItem> history,
  }) {
    final items = <ReceiptLineItem>[];
    final lines = rawText.split(RegExp(r'[\r\n]+'));
    int idx = 0;

    for (final raw in lines) {
      final line = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (line.length < 4) continue;
      if (_ignoreLine.hasMatch(line)) continue;

      final match = _linePriceRegex.firstMatch(line);
      if (match == null) continue;
      final label = (match.group(1) ?? '').replaceAll(RegExp(r'^[\d\s*xX\-]+'), '').trim();
      final priceRaw = (match.group(2) ?? '').replaceAll(',', '.');
      final price = double.tryParse(priceRaw) ?? 0;
      if (label.length < 2 || price <= 0.01 || price > 25000) continue;
      if (_ignoreLine.hasMatch(label)) continue;

      final catId = NaturalExpenseParser.guessCategoryId(
        label,
        categories: categories,
        history: history,
      );
      items.add(
        ReceiptLineItem(
          id: 'line_${idx++}',
          title: label,
          amount: price,
          categoryId: catId,
        ),
      );
    }
    return items;
  }
}
