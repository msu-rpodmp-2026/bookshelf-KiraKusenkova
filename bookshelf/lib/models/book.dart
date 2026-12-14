import 'reading_status.dart';
import 'library_item.dart';
import 'interfaces.dart';

class Book extends LibraryItem
    implements Searchable, Exportable, Comparable<Book> {
  final String id;
  @override
  final String title;
  final String author;
  final int year;
  final int pages;
  final Set<String> genres;
  final ReadingStatus status;
  final String? coverUrl;
  final String? notes;

  double? _rating;
  Book({
    String? id,
    required this.title,
    required this.author,
    this.year = 2024,
    this.pages = 100,
    Set<String>? genres,
    this.status = ReadingStatus.planned,
    this.coverUrl,
    double? rating,
    this.notes,
  })  : id = id ??
            '${title}_${author}_${year}_${DateTime.now().microsecondsSinceEpoch}',
        genres = genres ?? <String>{},
        _rating = rating {
    if (rating != null && (rating < 0 || rating > 5)) {
      throw ArgumentError('Оценка должна быть от 0 до 5');
    }
  }
  String get shortTitle =>
      title.length > 25 ? '${title.substring(0, 22)}...' : title;
  double get readingHours => pages / 50.0;
  int get age => DateTime.now().year - year;
  bool get isRated => _rating != null;
  double? get rating => _rating;

  set rating(double? value) {
    if (value != null && (value < 0 || value > 5)) {
      throw ArgumentError('Оценка должна быть от 0 до 5');
    }
    _rating = value;
  }

  @override
  bool matches(String query) {
    final q = query.toLowerCase();
    final inGenres = genres.any((g) => g.toLowerCase().contains(q));
    return title.toLowerCase().contains(q) ||
        author.toLowerCase().contains(q) ||
        inGenres;
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'author': author,
      'year': year,
      'pages': pages,
      'genres': genres.toList(),
      'status': status.name,
      'coverUrl': coverUrl,
      'rating': _rating,
      'notes': notes,
      if (rating != null) 'rating': _rating,
      if (coverUrl != null) 'coverUrl': coverUrl,
    };
  }

  factory Book.fromJson(Map<String, dynamic> j) {
    return Book(
      title: j['title'] as String? ?? 'Без названия',
      author: j['author'] as String? ?? 'Автор неизвестен',
      year: (j['year'] as num?)?.toInt() ?? 0,
      pages: (j['pages'] as num?)?.toInt() ?? 0,
      genres: (j['genres'] as List?)?.cast<String>().toSet() ?? <String>{},
      status: ReadingStatus.fromName(j['status'] as String? ?? ''),
      coverUrl: j['coverUrl'] as String?,
      rating: (j['rating'] as num?)?.toDouble(),
      notes: j['notes'] as String?,
    );
  }
  @override
  String toString() => '"$shortTitle" - $author ($year), $pages стр.';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Book &&
        other.title == title &&
        other.author == author &&
        other.year == year;
  }

  @override
  int get hashCode => Object.hash(title, author, year);

  @override
  int compareTo(Book other) => title.compareTo(other.title);

  Book copyWith({
    String? title,
    String? author,
    int? year,
    int? pages,
    Set<String>? genres,
    ReadingStatus? status,
    double? rating,
    String? notes,
    bool clearNotes = false,
  }) {
    return Book(
      id: id,
      title: title ?? this.title,
      author: author ?? this.author,
      year: year ?? this.year,
      pages: pages ?? this.pages,
      genres: genres ?? this.genres,
      status: status ?? this.status,
      coverUrl: coverUrl,
      rating: rating ?? _rating,
      notes: clearNotes ? null : (notes ?? this.notes),
    );
  }

  @override
  String describe() {
    return '"$title" - $author ($year). Статус: ${status.label}';
  }
}
