import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../models/book.dart';
import '../models/paper_book.dart';
import '../models/reading_status.dart';
import 'book_repository.dart';

class SqfliteBookRepository implements BookRepository {
  static const _table = 'books';
  Database? _db;

  Future<Database> get _database async => _db ??= await _open();
  Future<Database> _open() async {
    final dbPath = kIsWeb
        ? 'bookshelf.db'
        : p.join(
            (await getApplicationDocumentsDirectory()).path,
            'bookshelf.db',
          );
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
  CREATE TABLE $_table (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  author TEXT NOT NULL,
  year INTEGER NOT NULL DEFAULT 0,
  pages INTEGER NOT NULL DEFAULT 0,
  genres TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'planned',
  rating REAL,
  cover TEXT,
  notes TEXT,
  added INTEGER NOT NULL
    )
  ''');
        await db.execute(
          'CREATE INDEX idx_books_title ON $_table (title)',
        );
        await db.execute(
          'CREATE INDEX idx_books_status ON $_table (status)',
        );

        final demoBooks = [
          PaperBook(
            title: 'Война и мир',
            author: 'Л. Толстой',
            shelf: 'A-1',
            year: 1869,
            pages: 1274,
            genres: {'Классика'},
            status: ReadingStatus.planned,
          ),
          PaperBook(
            title: 'Книга, которой нет',
            author: 'Алекс Новак',
            shelf: 'B-2',
            year: 2015,
            pages: 178,
            genres: {'Нон-фикшен'},
            status: ReadingStatus.finished,
          ),
        ];
        for (final book in demoBooks) {
          final map = book.toMap()..remove('id');
          await db.insert(_table, map);
        }
      },
      onUpgrade: (db, oldV, newV) async {},
    );
  }

  @override
  Future<List<Book>> findAll({String? query, ReadingStatus? status}) async {
    final db = await _database;
    final where = <String>[];
    final args = <Object?>[];

    if (query != null && query.isNotEmpty) {
      where.add('(title LIKE ? OR author LIKE ?)');
      args
        ..add('%$query%')
        ..add('%$query%');
    }

    if (status != null) {
      where.add('status = ?');
      args.add(status.name);
    }

    final rows = await db.query(
      _table,
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'title COLLATE NOCASE',
    );
    return rows.map(Book.fromMap).toList();
  }

  @override
  Future<Book?> findById(int id) async {
    final db = await _database;
    final rows = await db.query(
      _table,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Book.fromMap(rows.first);
  }

  @override
  Future<Book> insert(Book book) async {
    final db = await _database;
    final map = book.toMap()..remove('id');
    final id = await db.insert(
      _table,
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return book.copyWith(dbId: id);
  }

  @override
  Future<void> update(Book book) async {
    if (book.dbId == null) return;
    final db = await _database;
    await db.update(
      _table,
      book.toMap(),
      where: 'id = ?',
      whereArgs: [book.dbId],
    );
  }

  @override
  Future<void> delete(int id) async {
    final db = await _database;
    await db.delete(
      _table,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<int> count() async {
    final db = await _database;
    final res = await db.rawQuery('SELECT COUNT(*) FROM $_table');
    return Sqflite.firstIntValue(res) ?? 0;
  }

  @override
  Future<Map<ReadingStatus, int>> statistics() async {
    final db = await _database;
    final rows = await db.rawQuery(
      'SELECT status, COUNT (*) as cnt FROM $_table GROUP BY status',
    );
    final result = {for (final s in ReadingStatus.values) s: 0};
    for (final row in rows) {
      final statusName = row['status'] as String?;
      final cnt = (row['cnt'] as num?)?.toInt() ?? 0;
      if (statusName != null) {
        final status = ReadingStatus.fromName(statusName);
        result[status] = cnt;
      }
    }
    return result;
  }

  @override
  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
