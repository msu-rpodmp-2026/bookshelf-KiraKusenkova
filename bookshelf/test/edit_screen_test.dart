// ignore:deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:bookshelf/models/book.dart';
import 'package:bookshelf/models/reading_status.dart';
import 'package:bookshelf/repositories/book_repository.dart';
import 'package:bookshelf/screens/edit_screen.dart';
import 'package:bookshelf/screens/home_screen.dart';
import 'package:bookshelf/state/library_model.dart';
import 'library_model_test.dart';
import 'package:bookshelf/screens/detail_screen.dart';

class FailingBookRepository extends FakeBookRepository {
  FailingBookRepository([super.initial]);

  @override
  Future<void> update(Book book) async {
    throw Exception('Сбой записи в SQLite');
  }

  @override
  Future<void> delete(int id) async {
    throw Exception('Сбой удаления из SQLite');
  }
}

void main() {
  testWidgets('1. Форма EditScreen показывает ошибку при пустом названии',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: EditScreen()));
    await tester.tap(find.byIcon(Icons.check));
    await tester.pump();

    expect(find.text('Введите название книги'), findsOneWidget);
  });

  testWidgets('2. HomeScreen отображает книги из LibraryModel через Provider',
      (tester) async {
    final repo = FakeBookRepository([
      Book(
        dbId: 1,
        title: 'Чистый код',
        author: 'Роберт Мартин',
        status: ReadingStatus.reading,
      ),
    ]);
    final model = LibraryModel(repo);
    await model.load();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<BookRepository>.value(value: repo),
          ChangeNotifierProvider<LibraryModel>.value(value: model),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Чистый код'), findsNWidgets(2));
  });

  testWidgets('3. Переключение FilterChip на HomeScreen фильтрует список',
      (tester) async {
    final repo = FakeBookRepository([
      Book(
        dbId: 1,
        title: 'Прочитанная книга',
        author: 'Автор 1',
        status: ReadingStatus.finished,
      ),
      Book(
        dbId: 2,
        title: 'Запланированная книга',
        author: 'Автор 2',
        status: ReadingStatus.planned,
      ),
    ]);
    final model = LibraryModel(repo);
    await model.load();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<BookRepository>.value(value: repo),
          ChangeNotifierProvider<LibraryModel>.value(value: model),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();

    await tester.tap(find.widgetWithText(FilterChip, 'Прочитана'));
    await tester.pump();

    expect(find.text('Прочитанная книга'), findsNWidgets(2));
    expect(find.text('Запланированная книга'), findsNothing);
  });
  testWidgets(
      '4. При сбое репозитория при удалении каталог сохраняет состояние и показывается ошибка',
      (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final book = Book(
      dbId: 1,
      title: 'Неудаляемая книга',
      author: 'Автор',
      status: ReadingStatus.planned,
    );
    final repo = FailingBookRepository([book]);
    final model = LibraryModel(repo);
    await model.load();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<BookRepository>.value(value: repo),
          ChangeNotifierProvider<LibraryModel>.value(value: model),
        ],
        child: MaterialApp(
          home: const HomeScreen(),
          onGenerateRoute: (settings) {
            if (settings.name == '/book') {
              return MaterialPageRoute<Object?>(
                builder: (_) => DetailScreen(book: settings.arguments as Book),
              );
            }
            return null;
          },
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Неудаляемая книга'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();

    expect(model.total, 1);
    expect(find.text('Неудаляемая книга'), findsOneWidget);
    expect(find.textContaining('Ошибка удаления:'), findsOneWidget);
    expect(find.text('«Неудаляемая книга» удалена'), findsNothing);
  });
}
