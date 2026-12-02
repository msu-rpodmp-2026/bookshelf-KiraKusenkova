// ignore:deprecated_member_use
import 'package:flutter/material.dart';
import '../models/book.dart';
import '../models/reading_status.dart';

class StatsScreen extends StatelessWidget {
  final List<Book> books;

  const StatsScreen({super.key, required this.books});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final total = books.length;
    final finished =
        books.where((b) => b.status == ReadingStatus.finished).length;
    final reading =
        books.where((b) => b.status == ReadingStatus.reading).length;
    final planned =
        books.where((b) => b.status == ReadingStatus.planned).length;
    final totalPages = books.fold<int>(0, (sum, b) => sum + b.pages);
    final totalHours = books.fold<double>(0, (sum, b) => sum + b.readingHours);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.menu_book),
            title: const Text('Всего книг в каталоге'),
            trailing: Text('$total', style: textTheme.titleMedium),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.check_circle_outline),
            title: const Text('Прочитано'),
            trailing: Text('$finished', style: textTheme.titleMedium),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.auto_stories),
            title: const Text('Читаю сейчас'),
            trailing: Text('$reading', style: textTheme.titleMedium),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.bookmark_border),
            title: const Text('Запланированно'),
            trailing: Text('$planned', style: textTheme.titleMedium),
          ),
        ),
        const Divider(height: 24),
        Card(
          child: ListTile(
            leading: const Icon(Icons.pages),
            title: const Text('Всего страниц'),
            trailing: Text('$totalPages', style: textTheme.titleMedium),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.schedule),
            title: const Text('Общее время чтения'),
            trailing: Text(
              '~${totalHours.toStringAsFixed(1)} ч',
              style: textTheme.titleMedium,
            ),
          ),
        ),
      ],
    );
  }
}
