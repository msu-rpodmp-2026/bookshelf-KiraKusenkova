// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../models/book.dart';
import '../models/reading_status.dart';
import '../widgets/book_card.dart';
import 'detail_screen.dart';
import 'package:provider/provider.dart';
import '../models/book_sort.dart';
import '../state/library_model.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Book? _selectedBook;

  void _showMessage(String msg, {SnackBarAction? action}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(msg),
        action: action,
      ),
    );
  }

  Future<void> _updateBook(Book updated) async {
    final model = context.read<LibraryModel>();
    final ok = await model.update(updated);
    if (!mounted) return;
    if (!ok) {
      _showMessage(
          'Ошибка сохранения: ${model.error ?? 'не удалось обновить'}');
      return;
    }
    setState(() => _selectedBook = updated);
    _showMessage('Изменения сохранены');
  }

  Future<void> _deleteBook(Book book) async {
    final model = context.read<LibraryModel>();
    final ok = await model.remove(book);
    if (!mounted) return;
    if (!ok) {
      _showMessage('Ошибка удаления: ${model.error ?? 'не удалось удалить'}');
      return;
    }
    if (_selectedBook?.dbId == book.dbId) {
      setState(() => _selectedBook = null);
    }
    _showMessage(
      '«${book.title}» удалена',
      action: SnackBarAction(
        label: 'Отменить',
        onPressed: () async {
          final restored = await model.undoRemove();
          if (mounted && !restored) {
            _showMessage('Ошибка восстановления: ${model.error}');
          }
        },
      ),
    );
  }

  Future<void> _openDetail(Book book) async {
    final result = await Navigator.of(context)
        .pushNamed<Object?>(AppRoutes.detail, arguments: book);

    if (!mounted) return;

    switch (result) {
      case Book updated:
        await _updateBook(updated);
      case 'deleted':
        await _deleteBook(book);
      default:
        break;
    }
  }

  Future<void> _showStatusSheet(Book book) async {
    final selectedStatus = await showModalBottomSheet<ReadingStatus>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Изменить состояние: ${book.shortTitle}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ...ReadingStatus.values.map(
              (s) => ListTile(
                leading: Icon(
                  s == book.status
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                ),
                title: Text(s.label),
                onTap: () => Navigator.of(context).pop(s),
              ),
            ),
          ],
        ),
      ),
    );

    if (!mounted || selectedStatus == null || selectedStatus == book.status) {
      return;
    }
    await _updateBook(book.copyWith(status: selectedStatus));
  }

  Future<void> _addBook() async {
    final created = await Navigator.of(context).pushNamed<Book>(AppRoutes.edit);
    if (!mounted || created == null) return;
    final model = context.read<LibraryModel>();
    final ok = await model.add(created);
    if (!mounted) return;
    if (!ok) {
      _showMessage(
          'Ошибка добавления: ${model.error ?? 'не удалось сохранить'}');
      return;
    }
    _showMessage('Книга «${created.title}» добавлена');
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<LibraryModel>();

    if (model.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (model.error != null && model.total == 0) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ошибка загрузки каталога: ${model.error}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.read<LibraryModel>().load(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final books = model.books;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('Все'),
                            selected: model.filter == null,
                            onSelected: (_) =>
                                context.read<LibraryModel>().setFilter(null),
                          ),
                          const SizedBox(width: 6),
                          ...ReadingStatus.values.map(
                            (s) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                label: Text(s.label),
                                selected: model.filter == s,
                                onSelected: (_) => context
                                    .read<LibraryModel>()
                                    .setFilter(model.filter == s ? null : s),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  PopupMenuButton<BookSort>(
                    tooltip: 'Сортировка',
                    icon: const Icon(Icons.sort),
                    initialValue: model.sort,
                    onSelected: (s) => context.read<LibraryModel>().setSort(s),
                    itemBuilder: (_) => BookSort.values
                        .map(
                          (s) => PopupMenuItem(value: s, child: Text(s.label)),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: books.isEmpty
                  ? const Center(child: Text('Каталог пуст'))
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth >= 700;

                        final list = ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          itemCount: books.length,
                          itemBuilder: (context, index) {
                            final book = books[index];
                            return BookCard(
                              key: ValueKey(book.id),
                              book: book,
                              onTap: () => isWide
                                  ? setState(() => _selectedBook = book)
                                  : _openDetail(book),
                              onLongPress: () => _showStatusSheet(book),
                            );
                          },
                        );

                        if (!isWide) return list;

                        final selected = _selectedBook != null
                            ? books.firstWhere(
                                (b) => b.dbId == _selectedBook!.dbId,
                                orElse: () => books.first,
                              )
                            : books.first;

                        return Row(
                          children: [
                            SizedBox(width: 320, child: list),
                            const VerticalDivider(width: 1),
                            Expanded(
                              child: DetailScreen(
                                book: selected,
                                showAppBar: false,
                                onBookUpdated: (updated) =>
                                    _updateBook(updated),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Добавить книгу',
        onPressed: _addBook,
        child: const Icon(Icons.add),
      ),
    );
  }
}
