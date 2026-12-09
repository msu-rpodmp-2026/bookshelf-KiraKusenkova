// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../models/book.dart';
import '../models/reading_status.dart';
import '../widgets/rating_stars.dart';

class DetailScreen extends StatefulWidget {
  final Book book;
  final bool showAppBar;
  final ValueChanged<Book>? onBookUpdated;

  const DetailScreen({
    super.key,
    required this.book,
    this.showAppBar = true,
    this.onBookUpdated,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Book _book;

  @override
  void initState() {
    super.initState();
    _book = widget.book;
  }

  @override
  void didUpdateWidget(covariant DetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _book = widget.book;
  }

  Future<void> _editBook() async {
    final updated = await Navigator.of(context)
        .pushNamed<Book>(AppRoutes.edit, arguments: _book);
    if (!mounted || updated == null) return;
    setState(() => _book = updated);
    if (widget.showAppBar) {
      Navigator.of(context).pop(updated);
    } else {
      widget.onBookUpdated?.call(updated);
    }
  }

  Future<void> _deleteBook() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить книгу?'),
        content: Text('Вы действительно хотите удалить «${_book.title}»?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      Navigator.of(context).pop('deleted');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(
              title: Text(_book.shortTitle),
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Редактировать',
                  onPressed: _editBook,
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Удалить',
                  onPressed: _deleteBook,
                ),
              ],
            )
          : null,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Hero(
                  tag: 'cover_${_book.id}',
                  child: SizedBox(
                    width: double.infinity,
                    height: 240,
                    child: (_book.coverUrl != null &&
                            _book.coverUrl!.isNotEmpty)
                        ? Image.network(
                            _book.coverUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _placeholder(colors),
                          )
                        : _placeholder(colors),
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surface.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('${_book.year}', style: textTheme.labelLarge),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_book.title, style: textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    _book.author,
                    style: textTheme.titleMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  RatingStars(
                    rating: _book.rating,
                    onChanged: (newRating) {
                      final rated = _book.copyWith(rating: newRating);
                      setState(() => _book = rated);
                      if (!widget.showAppBar) {
                        widget.onBookUpdated?.call(rated);
                      }
                    },
                  ),
                  if (_book.genres.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: _book.genres
                          .map((g) => Chip(label: Text(g)))
                          .toList(),
                    ),
                  ],
                  const Divider(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Expanded(
                        child: _StatItem(
                          label: 'Объём',
                          value: '${_book.pages} стр.',
                        ),
                      ),
                      Expanded(
                        child: _StatItem(
                          label: 'Время чтения',
                          value: '~${_book.readingHours.toStringAsFixed(1)} ч',
                        ),
                      ),
                      Expanded(
                        child: _StatItem(
                          label: 'Состояние',
                          value: _book.status.label,
                        ),
                      ),
                      Expanded(
                        child: _StatItem(
                          label: 'Оценка',
                          value: _book.rating != null
                              ? '${_book.rating} ★'
                              : 'Нет',
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Text('Описание', style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    'Здесь размещается аннотация к произведению "${_book.title}". '
                    'Книга написана автором ${_book.author} в ${_book.year} году и '
                    'насчитывает ${_book.pages} страниц.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () {
                            final finished = _book.copyWith(
                              status: ReadingStatus.finished,
                            );
                            if (widget.showAppBar) {
                              Navigator.of(context).pop(finished);
                            } else {
                              setState(() => _book = finished);
                              widget.onBookUpdated?.call(finished);
                              widget.onBookUpdated?.call(finished);
                            }
                          },
                          child: const Text('Отметить прочитанной'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _editBook,
                          child: const Text('Редактировать'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder(ColorScheme colors) {
    return Container(
      color: colors.surfaceContainerHighest,
      child: Icon(Icons.menu_book, size: 64, color: colors.onSurfaceVariant),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(
            value,
            key: ValueKey(value),
            style: textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}
