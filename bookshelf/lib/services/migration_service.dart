import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../models/book.dart';
import '../models/paper_book.dart';
import '../models/reading_status.dart';
import '../repositories/book_repository.dart';

class MigrationService {
  static Future<void> migrateIfNeeded(BookRepository repo) async {
    if (kIsWeb) {
      await _seedIfEmpty(repo);
      return;
    }

    try {
      final dir = await getApplicationDocumentsDirectory();
      final jsonFile = File(p.join(dir.path, 'library.json'));

      if (await jsonFile.exists()) {
        final content = await jsonFile.readAsString();
        final decoded = jsonDecode(content);
        final list = decoded is List
            ? decoded
            : (decoded is Map ? (decoded['items'] as List? ?? []) : []);

        for (final item in list) {
          if (item is Map<String, dynamic>) {
            await repo.insert(Book.fromJson(item));
          }
        }

        final backupPath = p.join(dir.path, 'library.json.bak');
        await jsonFile.rename(backupPath);
      }
    } catch (e) {
      debugPrint('Ошибка миграции library.json: $e');
    }

    await _seedIfEmpty(repo);
  }

  static Future<void> _seedIfEmpty(BookRepository repo) async {
    if (await repo.count() == 0) {
      await repo.insert(
        PaperBook(
          title: 'Война и мир',
          author: 'Л. Толстой',
          shelf: 'A-1',
          year: 1869,
          pages: 1274,
          genres: {'Классика'},
          status: ReadingStatus.planned,
        ),
      );
      await repo.insert(
        PaperBook(
          title: 'Книга, которой нет',
          author: 'Алекс Новак',
          shelf: 'B-2',
          year: 2015,
          pages: 178,
          genres: {'Нон-фикшен'},
          status: ReadingStatus.finished,
        ),
      );
    }
  }
}
