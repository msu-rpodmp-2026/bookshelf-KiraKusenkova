import 'package:flutter/widgets.dart';

import 'library_item.dart';
import 'book.dart';

class Library<T extends LibraryItem> {
  final List<T> _items = [];

  List<T> get items => List.unmodifiable(_items);
  int get count => _items.length;
  void add(T item) {
    if (!_items.contains(item)) {
      _items.add(item);
    } else {
      debugPrint('Такая книга уже была в библиотеке!');
    }
  }

  void addAll(Iterable<T> items) => _items.addAll(items);

  bool remove(T item) {
    return _items.remove(item);
  }

  void updateAt(int index, T item) {
    if (index >= 0 && index < _items.length) {
      _items[index] = item;
    }
  }

  void insert(int index, T item) {
    final safeIndex = index.clamp(0, _items.length);
    _items.insert(safeIndex, item);
  }

  void reorder(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) newIndex -= 1;
    final item = _items.removeAt(oldIndex);
    _items.insert(newIndex, item);
  }

  T? findByTitle(String title) {
    for (final item in _items) {
      if (item.title.toLowerCase() == title.toLowerCase()) {
        return item;
      }
    }
    return null;
  }

  Iterable<T> search(String query) {
    return _items.where((item) {
      if (item is Book) {
        return item.matches(query);
      }
      return item.title.toLowerCase().contains(query.toLowerCase());
    });
  }

  Iterable<T> where(bool Function(T) test) {
    return _items.where(test);
  }

  Map<String, int> countByGenre() {
    final Map<String, int> counts = {};
    for (final item in _items) {
      if (item is Book) {
        for (final genre in item.genres) {
          counts[genre] = (counts[genre] ?? 0) + 1;
        }
      }
    }
    return counts;
  }
}
