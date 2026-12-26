// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:bookshelf/main.dart';
import 'package:bookshelf/models/book.dart';
import 'package:bookshelf/models/reading_status.dart';
import 'package:bookshelf/repositories/sqflite_book_repository.dart';
import 'package:bookshelf/services/migration_service.dart';
import 'package:bookshelf/services/import_service.dart';
import 'package:provider/provider.dart';
import 'package:bookshelf/repositories/book_repository.dart';
import 'package:bookshelf/state/library_model.dart';
import 'package:bookshelf/state/settings_model.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tempDir = await Directory.systemTemp.createTemp('bookshelf_test_');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall methodCall) async => tempDir.path,
    );
  });

  tearDownAll(() async {
    try {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  testWidgets('Отображение демонстрационных книг из базы SQLite',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<BookRepository>(
            create: (_) => SqfliteBookRepository(),
            dispose: (_, repo) => repo.close(),
          ),
          ChangeNotifierProvider<LibraryModel>(
            create: (context) {
              final repo = context.read<BookRepository>();
              final model = LibraryModel(repo);
              MigrationService.migrateIfNeeded(repo).then((_) => model.load());
              return model;
            },
          ),
          ChangeNotifierProvider<SettingsModel>(
            create: (_) => SettingsModel()..load(),
          ),
        ],
        child: const BookShelfApp(),
      ),
    );

    for (int i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
      if (find.text('Война и мир').evaluate().isNotEmpty) break;
    }

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Библиотека'),
      ),
      findsOneWidget,
    );
    expect(find.text('Война и мир'), findsNWidgets(2));
    expect(find.text('Книга, которой нет'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
  });

  test('SqfliteBookRepository выполняет CRUD-операции и статистику', () async {
    final repo = SqfliteBookRepository();
    final inserted = await repo.insert(
      Book(
        title: "O'Reilly Dart",
        author: 'Автор',
        status: ReadingStatus.reading,
      ),
    );
    expect(inserted.dbId, isNotNull);

    final byId = await repo.findById(inserted.dbId!);
    expect(byId?.title, "O'Reilly Dart");

    final byStatus = await repo.findAll(status: ReadingStatus.reading);
    expect(byStatus.any((b) => b.dbId == inserted.dbId), isTrue);

    final stats = await repo.statistics();
    expect(stats[ReadingStatus.reading], greaterThanOrEqualTo(1));

    await repo.delete(inserted.dbId!);
    expect(await repo.findById(inserted.dbId!), isNull);
    await repo.close();
  });

  test('Book.copyWith сохраняет прежний id и очищает заметку', () {
    final book =
        Book(id: 'test_id', title: 'Тест', author: 'Автор', notes: 'Заметка');
    final updated = book.copyWith(title: 'Новое название');
    expect(updated.id, 'test_id');
    expect(updated.notes, 'Заметка');
    expect(updated.copyWith(clearNotes: true).notes, isNull);
  });

  test(
      'Миграция из library.json пропускает демоданные, а пустая БД не заполняется заново',
      () async {
    final jsonFile = File('${tempDir.path}/library.json');
    final bakFile = File('${tempDir.path}/library.json.bak');
    final dbFile = File('${tempDir.path}/bookshelf.db');

    if (await dbFile.exists()) await dbFile.delete();
    if (await bakFile.exists()) await bakFile.delete();

    await jsonFile.writeAsString(jsonEncode([
      {
        'title': 'Книга из JSON',
        'author': 'Тестовый Автор',
        'year': 2023,
        'pages': 300,
      },
    ]));

    final repo = SqfliteBookRepository();
    await MigrationService.migrateIfNeeded(repo);

    final booksAfterMigration = await repo.findAll();
    expect(booksAfterMigration.length, 1);
    expect(booksAfterMigration.first.title, 'Книга из JSON');
    expect(await jsonFile.exists(), isFalse);
    expect(await bakFile.exists(), isTrue);

    for (final b in booksAfterMigration) {
      await repo.delete(b.dbId!);
    }
    await repo.close();

    final reopenedRepo = SqfliteBookRepository();
    await MigrationService.migrateIfNeeded(reopenedRepo);
    expect(await reopenedRepo.findAll(), isEmpty);
    await reopenedRepo.close();
  });

  test(
      'ImportService.importFromFile читает файл с диска в изоляте и сохраняет в SQLite',
      () async {
    final service = ImportService();
    final filePath = await service.prepareSampleFile(
      count: 20000,
      corruptedCount: 10,
    );
    expect(await File(filePath).exists(), isTrue);

    final result = await service.importFromFile(filePath);
    expect(result.books.length, 19990);
    expect(result.skipped, 10);

    final repo = SqfliteBookRepository();
    await repo.insertAll(result.books);
    expect(await repo.count(), greaterThanOrEqualTo(19990));
    await repo.close();
  });
}
