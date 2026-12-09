// ignore:deprecated_member_use
import 'package:flutter/material.dart';
import '../models/book.dart';
import '../models/reading_status.dart';
import '../widgets/reading_donut.dart';

class StatsScreen extends StatelessWidget {
  final List<Book> books;

  const StatsScreen({super.key, required this.books});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final counts = {
      for (final status in ReadingStatus.values)
        status: books.where((b) => b.status == status).length,
    };

    final finished = counts[ReadingStatus.finished] ?? 0;
    final reading = counts[ReadingStatus.reading] ?? 0;
    final planned = counts[ReadingStatus.planned] ?? 0;
    final totalPages = books.fold<int>(0, (sum, b) => sum + b.pages);
    final totalHours = books.fold<double>(0, (sum, b) => sum + b.readingHours);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: ReadingDonut(counts: counts),
          ),
        ),
        const SizedBox(height: 12),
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
