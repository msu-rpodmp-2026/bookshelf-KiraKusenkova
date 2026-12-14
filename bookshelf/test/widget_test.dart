//ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bookshelf/main.dart';
import 'package:bookshelf/models/book.dart';

void main() {
  testWidgets('Отображение демонстрационных книг в каталоге',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BookShelfApp());

    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Библиотека'),
      ),
      findsOneWidget,
    );
    expect(find.text('Война и мир'), findsNWidgets(2));
    expect(find.text('Книга, которой нет'), findsOneWidget);
  });

  test('Book.copyWith сохраняет прежний id', () {
    final book = Book(id: 'test_id', title: 'Тест', author: 'Автор');
    final updated = book.copyWith(title: 'Новое название');
    expect(updated.id, 'test_id');
  });
  test('Book.copyWith очищает заметку при clearNotes: true и сохраняет иначе',
      () {
    final book = Book(title: 'Тест', author: 'Автор', notes: 'Заметка');
    expect(book.copyWith(title: 'Новое').notes, 'Заметка');
    expect(book.copyWith(clearNotes: true).notes, isNull);
  });
}
