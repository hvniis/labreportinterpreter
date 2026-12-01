import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/report_record.dart';

/// Local history. Everything stays on the phone (no login, no cloud) - as described in the thesis.
class HistoryDb {
  static Database? _db;

  static Future<Database> _open() async {
    final existing = _db;
    if (existing != null) return existing;
    final path = p.join(await getDatabasesPath(), 'lab_reports.db');
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (d, v) async {
        await d.execute('''
          CREATE TABLE reports(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at TEXT NOT NULL,
            report_date TEXT,
            lang TEXT,
            extraction TEXT NOT NULL,
            interp_en TEXT,
            interp_ms TEXT,
            attention INTEGER,
            watch INTEGER,
            normal INTEGER,
            tags TEXT
          )''');
      },
    );
    _db = db;
    return db;
  }

  static Future<int> insert(ReportRecord r) async {
    final db = await _open();
    return db.insert('reports', r.toMap());
  }

  static Future<void> update(ReportRecord r) async {
    if (r.id == null) return;
    final db = await _open();
    await db.update('reports', r.toMap(), where: 'id = ?', whereArgs: [r.id]);
  }

  static Future<List<ReportRecord>> all() async {
    final db = await _open();
    final rows = await db.query('reports', orderBy: 'created_at DESC');
    final list = rows.map(ReportRecord.fromMap).toList();
    list.sort((a, b) => b.sortDate.compareTo(a.sortDate)); // newest report date first
    return list;
  }

  static Future<void> delete(int id) async {
    final db = await _open();
    await db.delete('reports', where: 'id = ?', whereArgs: [id]);
  }
}
