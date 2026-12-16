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
  final int? dbId;
  final DateTime added;

  double? _rating;
  Book({
    String? id,
    this.dbId,
    required this.title,
    required this.author,
    this.year = 2024,
    this.pages = 100,
    Set<String>? genres,
    this.status = ReadingStatus.planned,
    this.coverUrl,
    this.notes,
    double? rating,
    DateTime? added,
  })  : id = id ??
            (dbId != null
                ? 'db_$dbId'
                : '${title}_${author}_${year}_${DateTime.now().microsecondsSinceEpoch}'),
        added = added ?? DateTime.now(),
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
    int? dbId,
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
      dbId: dbId ?? this.dbId,
      title: title ?? this.title,
      author: author ?? this.author,
      year: year ?? this.year,
      pages: pages ?? this.pages,
      genres: genres ?? this.genres,
      status: status ?? this.status,
      coverUrl: coverUrl,
      rating: rating ?? _rating,
      notes: clearNotes ? null : (notes ?? this.notes),
      added: added,
    );
  }

  @override
  String describe() {
    return '"$title" - $author ($year). Статус: ${status.label}';
  }

  Map<String, Object?> toMap() => {
        if (dbId != null) 'id': dbId,
        'title': title,
        'author': author,
        'year': year,
        'pages': pages,
        'genres': genres.join(','),
        'status': status.name,
        'rating': _rating,
        'cover': coverUrl,
        'notes': notes,
        'added': added.millisecondsSinceEpoch,
      };

  factory Book.fromMap(Map<String, Object?> m) {
    final rawGenres = (m['genres'] as String?) ?? '';
    final parsedGenres = rawGenres
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final rawStatus = (m['status'] as String?) ?? 'planned';
    final status = ReadingStatus.fromName(rawStatus);
    final rowId = (m['id'] as num?)?.toInt();

    return Book(
      id: rowId != null ? 'db_$rowId' : null,
      dbId: rowId,
      title: m['title'] as String,
      author: m['author'] as String,
      year: (m['year'] as num?)?.toInt() ?? 0,
      pages: (m['pages'] as num?)?.toInt() ?? 0,
      genres: parsedGenres,
      status: status,
      rating: (m['rating'] as num?)?.toDouble(),
      coverUrl: m['cover'] as String?,
      notes: m['notes'] as String?,
      added: DateTime.fromMillisecondsSinceEpoch(
          (m['added'] as num?)?.toInt() ?? 0),
    );
  }
}
