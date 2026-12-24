import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/book.dart';
import '../models/reading_status.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ImportResult {
  final List<Book> books;
  final int skipped;
  final int elapsedMs;

  const ImportResult(this.books, this.skipped, {this.elapsedMs = 0});
}

ImportResult parseCatalogIsolate(String raw) {
  final sw = Stopwatch()..start();
  final decoded = jsonDecode(raw);
  final list = (decoded is List ? decoded : decoded['books'] as List);
  final books = <Book>[];
  var skipped = 0;

  for (final item in list) {
    try {
      if (item is! Map<String, dynamic>) {
        skipped++;
        continue;
      }
      final title = item['title'];
      final author = item['author'];
      if (title is! String ||
          title.trim().isEmpty ||
          author is! String ||
          author.trim().isEmpty) {
        skipped++;
        continue;
      }
      books.add(Book.fromJson(item));
    } catch (_) {
      skipped++;
    }
  }

  books.sort((a, b) => a.title.compareTo(b.title));
  sw.stop();
  return ImportResult(books, skipped, elapsedMs: sw.elapsedMilliseconds);
}

String _encodeCatalogIsolate(List<Map<String, dynamic>> items) {
  return jsonEncode(items);
}

class ImportService {
  Future<String> prepareSampleFile({
    int count = 20000,
    int corruptedCount = 10,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final filePath = p.join(dir.path, 'catalog_20000.json');
    final file = File(filePath);
    if (!await file.exists()) {
      final raw = generateSampleCatalogJson(
        count: count,
        corruptedCount: corruptedCount,
      );
      await file.writeAsString(raw);
    }
    return filePath;
  }

  Future<ImportResult> importOnMainThread(String raw) async {
    return parseCatalogIsolate(raw);
  }

  Future<ImportResult> importFromRawIsolate(String raw) async {
    return compute(parseCatalogIsolate, raw);
  }

  Future<ImportResult> importFromFile(String path) async {
    final raw = await File(path).readAsString();
    return compute(parseCatalogIsolate, raw);
  }

  Future<void> exportToFile(String path, List<Book> books) async {
    final maps = books.map((b) => b.toJson()).toList();
    final jsonStr = await compute(_encodeCatalogIsolate, maps);
    await File(path).writeAsString(jsonStr);
  }

  static String generateSampleCatalogJson({
    int count = 20000,
    int corruptedCount = 10,
  }) {
    final list = List<Map<String, dynamic>>.generate(count, (i) {
      if (i < corruptedCount) {
        return {'title': '', 'author': null, 'year': 'broken'};
      }
      return {
        'title': 'Импортированная книга №${i + 1}',
        'author': 'Автор ${(i % 100) + 1}',
        'year': 1980 + (i % 45),
        'pages': 120 + (i % 450),
        'genres': ['Каталог'],
        'status': ReadingStatus.values[i % ReadingStatus.values.length].name,
      };
    });
    return jsonEncode(list);
  }
}
