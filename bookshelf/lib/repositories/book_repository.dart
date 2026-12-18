import '../models/book.dart';
import '../models/reading_status.dart';

abstract interface class BookRepository {
  Future<List<Book>> findAll({String? query, ReadingStatus? status});
  Future<Book?> findById(int id);
  Future<Book> insert(Book book);
  Future<void> update(Book book);
  Future<void> delete(int id);
  Future<int> count();
  Future<Map<ReadingStatus, int>> statistics();
  Future<void> insertAll(List<Book> books);
  Future<void> close();
}
