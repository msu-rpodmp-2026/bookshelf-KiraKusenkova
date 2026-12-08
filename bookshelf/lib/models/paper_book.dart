import 'book.dart';
import 'mixins.dart';

class PaperBook extends Book with Ratable, Loggable, Borrowable {
  final String shelf;
  PaperBook({
    super.id,
    required super.title,
    required super.author,
    required this.shelf,
    super.year,
    super.pages,
    super.genres,
    super.status,
    super.coverUrl,
    super.rating,
  });

  @override
  String describe() {
    return '"$title" - бумажная книга. Автор: $author. Полка: $shelf.';
  }
}
