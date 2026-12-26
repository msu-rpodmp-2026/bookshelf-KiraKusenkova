import 'package:flutter/foundation.dart';
import '../models/book.dart';
import '../models/book_sort.dart';
import '../models/reading_status.dart';
import '../repositories/book_repository.dart';

class LibraryModel extends ChangeNotifier {
  final BookRepository _repository;
  LibraryModel(this._repository);

  List<Book> _books = const [];
  bool _loading = false;
  String? _error;

  String _query = '';
  ReadingStatus? _filter;
  BookSort _sort = BookSort.title;
  Book? _lastRemoved;

  List<Book> get books {
    final q = _query.trim().toLowerCase();
    final filtered = _books.where((b) {
      if (_filter != null && b.status != _filter) return false;
      if (q.isNotEmpty && !b.matches(q)) return false;
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (_sort) {
        BookSort.title =>
          a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        BookSort.author =>
          a.author.toLowerCase().compareTo(b.author.toLowerCase()),
        BookSort.year => b.year.compareTo(a.year),
        BookSort.rating => (b.rating ?? -1).compareTo(a.rating ?? -1),
      };
    });
    return List.unmodifiable(filtered);
  }

  List<Book> get allBooks => List.unmodifiable(_books);
  bool get isLoading => _loading;
  String? get error => _error;
  String get query => _query;
  ReadingStatus? get filter => _filter;
  BookSort get sort => _sort;
  bool get canUndo => _lastRemoved != null;

  int get total => _books.length;
  int get finishedCount =>
      _books.where((b) => b.status == ReadingStatus.finished).length;

  Map<ReadingStatus, int> get statistics {
    final result = {for (final s in ReadingStatus.values) s: 0};
    for (final b in _books) {
      result[b.status] = (result[b.status] ?? 0) + 1;
    }
    return result;
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _books = await _repository.findAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> add(Book book) async {
    _error = null;
    try {
      final inserted = await _repository.insert(book);
      _books = [..._books, inserted];
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> addMany(List<Book> items) async {
    if (items.isEmpty) return;
    _error = null;
    try {
      await _repository.insertAll(items);
      _books = await _repository.findAll();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<bool> update(Book book) async {
    _error = null;
    try {
      await _repository.update(book);
      _books = [
        for (final b in _books)
          if (b.dbId != null && b.dbId == book.dbId) book else b,
      ];
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> remove(Book book) async {
    if (book.dbId == null) return false;
    _error = null;
    try {
      _lastRemoved = book;
      await _repository.delete(book.dbId!);
      _books = _books.where((b) => b.dbId != book.dbId).toList();
      notifyListeners();
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> undoRemove() async {
    final book = _lastRemoved;
    if (book == null) return false;
    final restored = await add(book.copyWith(dbId: null));
    if (restored) {
      _lastRemoved = null;
    }
    return restored;
  }

  void search(String query) {
    if (_query == query) return;
    _query = query;
    notifyListeners();
  }

  void setFilter(ReadingStatus? status) {
    if (_filter == status) return;
    _filter = status;
    notifyListeners();
  }

  void setSort(BookSort sort) {
    if (_sort == sort) return;
    _sort = sort;
    notifyListeners();
  }
}
