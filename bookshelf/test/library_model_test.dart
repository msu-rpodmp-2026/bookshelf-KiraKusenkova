import 'package:flutter_test/flutter_test.dart';
import 'package:bookshelf/models/book.dart';
import 'package:bookshelf/models/book_sort.dart';
import 'package:bookshelf/models/reading_status.dart';
import 'package:bookshelf/repositories/book_repository.dart';
import 'package:bookshelf/state/library_model.dart';

class FakeBookRepository implements BookRepository {
  final List<Book> _items;
  int _nextId = 1;

  FakeBookRepository([List<Book>? initial])
      : _items = List<Book>.from(initial ?? []);

  @override
  Future<List<Book>> findAll({String? query, ReadingStatus? status}) async =>
      List<Book>.from(_items);

  @override
  Future<Book?> findById(int id) async {
    for (final b in _items) {
      if (b.dbId == id) return b;
    }
    return null;
  }

  @override
  Future<Book> insert(Book book) async {
    final saved = book.copyWith(dbId: book.dbId ?? _nextId++);
    _items.add(saved);
    return saved;
  }

  @override
  Future<void> insertAll(List<Book> books) async {
    for (final b in books) {
      await insert(b);
    }
  }

  @override
  Future<void> update(Book book) async {
    final idx = _items.indexWhere((b) => b.dbId == book.dbId);
    if (idx != -1) _items[idx] = book;
  }

  @override
  Future<void> delete(int id) async {
    _items.removeWhere((b) => b.dbId == id);
  }

  @override
  Future<int> count() async => _items.length;

  @override
  Future<Map<ReadingStatus, int>> statistics() async {
    final res = {for (final s in ReadingStatus.values) s: 0};
    for (final b in _items) {
      res[b.status] = (res[b.status] ?? 0) + 1;
    }
    return res;
  }

  @override
  Future<void> close() async {}
}

void main() {
  final bookRead = Book(
    dbId: 1,
    title: 'Мастер и Маргарита',
    author: 'М. Булгаков',
    year: 1967,
    pages: 480,
    status: ReadingStatus.finished,
  );
  final bookPlanned = Book(
    dbId: 2,
    title: 'Атлант расправил плечи',
    author: 'Айн Рэнд',
    year: 1957,
    pages: 1168,
    status: ReadingStatus.planned,
  );

  test('1. Фильтр по состоянию оставляет только прочитанные', () async {
    final repository = FakeBookRepository([bookRead, bookPlanned]);
    final model = LibraryModel(repository);

    await model.load();
    model.setFilter(ReadingStatus.finished);

    expect(model.books, [bookRead]);
  });

  test('2. Поиск не учитывает регистр символов', () async {
    final repository = FakeBookRepository([bookRead, bookPlanned]);
    final model = LibraryModel(repository);

    await model.load();
    model.search('мастер');

    expect(model.books.length, 1);
    expect(model.books.first.title, 'Мастер и Маргарита');
  });

  test('3. Статистика корректно считает книги по состояниям', () async {
    final repository = FakeBookRepository([bookRead, bookPlanned]);
    final model = LibraryModel(repository);

    await model.load();

    expect(model.total, 2);
    expect(model.finishedCount, 1);
    expect(model.statistics[ReadingStatus.finished], 1);
    expect(model.statistics[ReadingStatus.planned], 1);
  });

  test('4. Удаление и отмена удаления (undoRemove) восстанавливают книгу',
      () async {
    final repository = FakeBookRepository([bookRead, bookPlanned]);
    final model = LibraryModel(repository);

    await model.load();
    await model.remove(bookRead);
    expect(model.total, 1);
    expect(model.canUndo, isTrue);

    await model.undoRemove();
    expect(model.total, 2);
    expect(model.canUndo, isFalse);
  });

  test('5. Сортировка по году издания упорядочивает книги от новых к старым',
      () async {
    final repository = FakeBookRepository([bookPlanned, bookRead]);
    final model = LibraryModel(repository);

    await model.load();
    model.setSort(BookSort.year);

    expect(model.books.first.year, 1967);
    expect(model.books.last.year, 1957);
  });
}
