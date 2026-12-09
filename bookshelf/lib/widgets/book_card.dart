// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../models/book.dart';

class BookCard extends StatefulWidget {
  final Book book;
  final VoidCallback? onTap;

  const BookCard({
    super.key,
    required this.book,
    this.onTap,
  });
  @override
  State<BookCard> createState() => _BookCardState();
}

class _BookCardState extends State<BookCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;
    final book = widget.book;

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: book.status.isDone ? 0.6 : 1.0,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(12),
            color: _expanded
                ? colors.surfaceContainerHighest.withValues(alpha: 0.4)
                : Colors.transparent,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Hero(
                  tag: 'cover_${book.id}',
                  child: SizedBox(
                    width: 56,
                    height: 84,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _buildCover(colors, book),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        style: textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.author,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Chip(
                            label: Text(
                              '${book.year}',
                              style: textTheme.labelSmall,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text(
                              book.status.label,
                              style: textTheme.labelSmall,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      if (_expanded) ...[
                        const SizedBox(height: 8),
                        Text(
                          '${book.pages} стр. • ~${book.readingHours.toStringAsFixed(1)} ч чтения',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                  ),
                  tooltip: _expanded ? 'Свернуть' : 'Подробнее',
                  onPressed: () => setState(() => _expanded = !_expanded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCover(ColorScheme colors, Book book) {
    final url = book.coverUrl;
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholderCover(colors),
      );
    }
    return _placeholderCover(colors);
  }

  Widget _placeholderCover(ColorScheme colors) {
    return Container(
      color: colors.surfaceContainerHighest,
      child: Icon(
        Icons.book,
        color: colors.onSurfaceVariant,
      ),
    );
  }
}
