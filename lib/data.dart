import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Profile {
  const Profile(this.id, this.name, this.isDefault);
  final int id;
  final String name;
  final bool isDefault;
}

class Tag {
  const Tag(this.id, this.name, this.color);
  final int id;
  final String name;
  final Color color;
}

class Txn {
  const Txn(this.id, this.amount, this.tagId, this.date);
  final int id;
  final double amount;
  final int tagId;
  final DateTime date;
}

class Cur {
  const Cur(this.symbol, this.name, this.locale);
  final String symbol, name, locale;
}

const currencies = {
  'INR': Cur('₹', 'Indian Rupee', 'en_IN'),
  'USD': Cur(r'$', 'US Dollar', 'en_US'),
  'EUR': Cur('€', 'Euro', 'en_IE'),
  'GBP': Cur('£', 'British Pound', 'en_GB'),
};

const _seed = [
  ('Groceries', 0xFF15803D),
  ('Rent', 0xFF1D4ED8),
  ('Transport', 0xFFB45309),
  ('Dining', 0xFFC2410C),
  ('Fun', 0xFF6D28D9),
  ('Health', 0xFF0F766E),
];

final _iso = DateFormat('yyyy-MM-dd');

class AppDb {
  Database? _d;

  Future<Database> get _db async => _d ??= await _open();

  Future<Database> _open() async {
    return openDatabase(
      join(await getDatabasesPath(), 'expense_tracker.db'),
      version: 2,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, _) async {
        await _schema(d);
        await d.execute(
          'CREATE TABLE settings(key TEXT PRIMARY KEY, value TEXT NOT NULL)');
        final pid = await d.insert('profiles', {'name': 'Default', 'is_default': 1});
        await _seedTags(d, pid);
        await d.insert('settings', {'key': 'current_profile', 'value': '$pid'});
      },
      onUpgrade: (d, oldV, _) async {
        if (oldV < 2) await _migrate1to2(d);
      },
    );
  }

  /// profiles -> tags -> transactions (deleting a profile cascades down).
  static Future<void> _schema(DatabaseExecutor d) async {
    await d.execute(
      'CREATE TABLE profiles(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL UNIQUE COLLATE NOCASE, is_default INTEGER NOT NULL DEFAULT 0)');
    await d.execute(
      'CREATE TABLE tags(id INTEGER PRIMARY KEY AUTOINCREMENT, profile_id INTEGER NOT NULL REFERENCES profiles(id) ON DELETE CASCADE, name TEXT NOT NULL COLLATE NOCASE, color INTEGER NOT NULL, UNIQUE(profile_id, name))');
    await d.execute(
      'CREATE TABLE transactions(id INTEGER PRIMARY KEY AUTOINCREMENT, amount REAL NOT NULL, tag_id INTEGER NOT NULL REFERENCES tags(id) ON DELETE CASCADE, date TEXT NOT NULL)');
    await d.execute('CREATE INDEX idx_tx_date ON transactions(date)');
  }

  static Future<void> _seedTags(DatabaseExecutor d, int profileId) async {
    for (final t in _seed) {
      await d.insert('tags', {'profile_id': profileId, 'name': t.$1, 'color': t.$2});
    }
  }

  /// v1 (no profiles) -> v2: every existing tag and transaction moves to the Default profile.
  static Future<void> _migrate1to2(Database d) async {
    await d.execute('DROP INDEX IF EXISTS idx_tx_date');
    await d.execute('ALTER TABLE transactions RENAME TO tx_old');
    await d.execute('ALTER TABLE tags RENAME TO tags_old');
    await _schema(d);
    final pid = await d.insert('profiles', {'name': 'Default', 'is_default': 1});
    await d.execute(
      'INSERT INTO tags(id, profile_id, name, color) SELECT id, ?, name, color FROM tags_old',
      [pid]);
    await d.execute(
      'INSERT INTO transactions(id, amount, tag_id, date) SELECT id, amount, tag_id, date FROM tx_old');
    await d.execute('DROP TABLE tx_old');
    await d.execute('DROP TABLE tags_old');
    await d.insert('settings', {'key': 'current_profile', 'value': '$pid'},
                   conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---- profiles
  Future<List<Profile>> profiles() async {
    final rows = await (await _db)
      .query('profiles', orderBy: 'is_default DESC, name COLLATE NOCASE');
    return rows
      .map((r) => Profile(r['id'] as int, r['name'] as String, (r['is_default'] as int) == 1))
      .toList();
  }

  Future<int> insertProfile(String name) async => (await _db).transaction((t) async {
    final id = await t.insert('profiles', {'name': name, 'is_default': 0});
    await _seedTags(t, id);
    return id;
  });

  /// The default profile can never be deleted.
  Future<void> deleteProfile(int id) async => (await _db)
    .delete('profiles', where: 'id = ? AND is_default = 0', whereArgs: [id]);

  // ---- tags
  Future<List<Tag>> tags(int profileId) async {
    final rows = await (await _db).query('tags',
                                         where: 'profile_id = ?', whereArgs: [profileId], orderBy: 'name COLLATE NOCASE');
    return rows
      .map((r) => Tag(r['id'] as int, r['name'] as String, Color(r['color'] as int)))
      .toList();
  }

  Future<int> insertTag(int profileId, String name, Color c) async => (await _db)
    .insert('tags', {'profile_id': profileId, 'name': name, 'color': c.toARGB32()});

  Future<void> updateTag(int id, String name, Color c) async => (await _db).update(
    'tags', {'name': name, 'color': c.toARGB32()},
    where: 'id = ?', whereArgs: [id]);

  Future<void> deleteTag(int id) async =>
    (await _db).delete('tags', where: 'id = ?', whereArgs: [id]);

  // ---- transactions (belong to a profile through their tag)
  Future<List<Txn>> txns(int profileId) async {
    final rows = await (await _db).rawQuery(
      'SELECT t.id, t.amount, t.tag_id, t.date FROM transactions t '
      'JOIN tags g ON g.id = t.tag_id WHERE g.profile_id = ? '
      'ORDER BY t.date DESC, t.id DESC',
      [profileId]);
    return rows.map((r) {
      final p = DateTime.parse(r['date'] as String);
      return Txn(r['id'] as int, (r['amount'] as num).toDouble(),
                 r['tag_id'] as int, DateTime(p.year, p.month, p.day));
    }).toList();
  }

  Future<void> insertTxn(double a, int tagId, DateTime date) async =>
    (await _db).insert('transactions',
                         {'amount': a, 'tag_id': tagId, 'date': _iso.format(date)});

  Future<void> deleteTxn(int id) async =>
    (await _db).delete('transactions', where: 'id = ?', whereArgs: [id]);

  /// Spend per profile in [from, to) - shown in the profile switcher.
  Future<Map<int, double>> profileTotals(DateTime from, DateTime to) async {
    final rows = await (await _db).rawQuery(
      'SELECT g.profile_id AS pid, SUM(t.amount) AS total FROM transactions t '
      'JOIN tags g ON g.id = t.tag_id WHERE t.date >= ? AND t.date < ? '
      'GROUP BY g.profile_id',
      [_iso.format(from), _iso.format(to)]);
    return {for (final r in rows) r['pid'] as int: (r['total'] as num).toDouble()};
  }

  // ---- settings
  Future<String?> setting(String k) async {
    final r = await (await _db).query('settings', where: 'key = ?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['value'] as String;
  }

  Future<void> setSetting(String k, String v) async => (await _db).insert(
    'settings', {'key': k, 'value': v},
    conflictAlgorithm: ConflictAlgorithm.replace);
}

class AppState extends ChangeNotifier {
  AppState(this._db);
  final AppDb _db;
  List<Profile> profiles = [];
  int profileId = 0;
  List<Tag> tags = []; // tags of the selected profile
  List<Txn> txns = []; // transactions of the selected profile
  String currency = 'INR';
  bool loaded = false;

  Profile get profile =>
    profiles.firstWhere((p) => p.id == profileId, orElse: () => profiles.first);

  Future<void> load() async {
    profiles = await _db.profiles();
    final saved = int.tryParse(await _db.setting('current_profile') ?? '');
    profileId = profiles.any((p) => p.id == saved)
      ? saved!
      : profiles.firstWhere((p) => p.isDefault, orElse: () => profiles.first).id;
    tags = await _db.tags(profileId);
    txns = await _db.txns(profileId);
    currency = await _db.setting('currency') ?? 'INR';
    loaded = true;
    notifyListeners();
  }

  Future<void> selectProfile(int id) async {
    await _db.setSetting('current_profile', '$id');
    await load();
  }

  /// Creates the profile (with the starter tags) and switches to it.
  Future<void> addProfile(String name) async {
    final id = await _db.insertProfile(name);
    await _db.setSetting('current_profile', '$id');
    await load();
  }

  /// Deletes a profile with its tags and transactions; falls back to Default if it was active.
  Future<void> deleteProfile(int id) async {
    await _db.deleteProfile(id);
    await load();
  }

  /// This month's spend for every profile (profile id -> amount).
  Future<Map<int, double>> profileMonthTotals() {
    final n = DateTime.now();
    return _db.profileTotals(DateTime(n.year, n.month), DateTime(n.year, n.month + 1));
  }

  Tag? tagById(int id) {
    for (final t in tags) {
      if (t.id == id) return t;
    }
    return null;
  }

  String fmt(double v) {
    final c = currencies[currency]!;
    return NumberFormat.currency(locale: c.locale, symbol: c.symbol).format(v);
  }

  bool _in(Txn t, DateTime m) => t.date.year == m.year && t.date.month == m.month;

  double monthTotal(DateTime m) =>
    txns.where((t) => _in(t, m)).fold(0.0, (a, t) => a + t.amount);

  /// Days used as the divisor for month [m]'s daily average:
  /// current month -> today's day number (month start up to today),
  /// any other month -> the full length of that month.
  int avgDays(DateTime m, [DateTime? now]) {
    final t = now ?? DateTime.now();
    final cur = m.year == t.year && m.month == t.month;
    return cur ? t.day : DateUtils.getDaysInMonth(m.year, m.month);
  }

  /// Average spend per day for month [m].
  /// For the current month only transactions up to today count.
  double dailyAverage(DateTime m, [DateTime? now]) {
    final t0 = now ?? DateTime.now();
    final t = DateTime(t0.year, t0.month, t0.day);
    final cur = m.year == t.year && m.month == t.month;
    final spent = txns
      .where((x) => _in(x, m) && (!cur || !x.date.isAfter(t)))
      .fold(0.0, (a, x) => a + x.amount);
    return spent / avgDays(m, t);
  }

  // ---- yearly report helpers

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Spend in year [y]; for the current year only up to today.
  double _spentYear(int y, DateTime today) => txns
    .where((t) => t.date.year == y && (y != today.year || !t.date.isAfter(today)))
    .fold(0.0, (a, t) => a + t.amount);

  /// Days used as divisor for a year's daily average:
  /// current year -> day-of-year of today (Jan 1 up to today), otherwise the full year (365/366).
  int avgDaysYear(int y, [DateTime? now]) {
    final t = _dateOnly(now ?? DateTime.now());
    final start = DateTime.utc(y, 1, 1);
    if (y == t.year) {
      return DateTime.utc(t.year, t.month, t.day).difference(start).inDays + 1;
    }
    return DateTime.utc(y + 1, 1, 1).difference(start).inDays;
  }

  /// Months used as divisor for a year's monthly average: current year -> today's month number, else 12.
  int avgMonthsYear(int y, [DateTime? now]) {
    final t = _dateOnly(now ?? DateTime.now());
    return y == t.year ? t.month : 12;
  }

  double dailyAverageYear(int y, [DateTime? now]) {
    final t = _dateOnly(now ?? DateTime.now());
    return _spentYear(y, t) / avgDaysYear(y, t);
  }

  double monthlyAverageYear(int y, [DateTime? now]) {
    final t = _dateOnly(now ?? DateTime.now());
    return _spentYear(y, t) / avgMonthsYear(y, t);
  }

  Map<Tag, double> spendByTagYear(int y) {
    final r = <Tag, double>{};
    for (final t in txns.where((t) => t.date.year == y)) {
      final g = tagById(t.tagId);
      if (g != null) r[g] = (r[g] ?? 0) + t.amount;
    }
    return r;
  }

  // ---- summary card helpers

  bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

  double spentOn(DateTime day) =>
    txns.where((t) => _sameDay(t.date, day)).fold(0.0, (a, t) => a + t.amount);

  int countOn(DateTime day) => txns.where((t) => _sameDay(t.date, day)).length;

  int monthCount(DateTime m) => txns.where((t) => _in(t, m)).length;

  /// % change of this month's spend so far vs the same days of last month.
  /// Returns null when last month has nothing to compare with.
  double? vsLastMonth(DateTime now) {
    final today = _dateOnly(now);
    final prevMonth = DateTime(today.year, today.month - 1);
    final prevLen = DateUtils.getDaysInMonth(prevMonth.year, prevMonth.month);
    final cutoff = today.day < prevLen ? today.day : prevLen;
    final prev = txns
      .where((t) => _in(t, prevMonth) && t.date.day <= cutoff)
      .fold(0.0, (a, t) => a + t.amount);
    if (prev <= 0) return null;
    final cur = txns
      .where((t) => _in(t, today) && !t.date.isAfter(today))
      .fold(0.0, (a, t) => a + t.amount);
    return (cur - prev) / prev * 100;
  }

  Map<Tag, double> spendByTag(DateTime m) {
    final r = <Tag, double>{};
    for (final t in txns.where((t) => _in(t, m))) {
      final g = tagById(t.tagId);
      if (g != null) r[g] = (r[g] ?? 0) + t.amount;
    }
    return r;
  }

  Future<int> addTag(String name, Color c) async {
    final id = await _db.insertTag(profileId, name, c);
    await load();
    return id;
  }

  /// Number of transactions (in the selected profile) that use this tag.
  int txnCountForTag(int tagId) => txns.where((t) => t.tagId == tagId).length;

  Future<void> updateTag(int id, String name, Color c) async {
    await _db.updateTag(id, name, c);
    await load();
  }

  Future<void> deleteTag(int id) async {
    await _db.deleteTag(id);
    await load();
  }

  Future<void> addTxn(double a, int tagId, DateTime d) async {
    await _db.insertTxn(a, tagId, d);
    await load();
  }

  Future<void> deleteTxn(int id) async {
    await _db.deleteTxn(id);
    await load();
  }

  Future<void> setCurrency(String c) async {
    await _db.setSetting('currency', c);
    currency = c;
    notifyListeners();
  }
}
