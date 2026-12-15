// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:bookshelf/main.dart';
import 'package:bookshelf/models/book.dart';
import 'package:bookshelf/models/reading_status.dart';
import 'package:bookshelf/repositories/sqflite_book_repository.dart';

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
    await tester.pumpWidget(const BookShelfApp());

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
  test('Демо-книги создаются только при первой инициализации базы', () async {
    final repo = SqfliteBookRepository();
    final initialBooks = await repo.findAll();
    expect(initialBooks.length, 2);

    for (final book in initialBooks) {
      await repo.delete(book.dbId!);
    }
    expect(await repo.count(), 0);
    await repo.close();

    final reopenedRepo = SqfliteBookRepository();
    expect(await reopenedRepo.findAll(), isEmpty);
    await reopenedRepo.close();
  });
}
