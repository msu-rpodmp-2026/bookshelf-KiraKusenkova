// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../models/book.dart';
import '../models/reading_status.dart';
import '../repositories/book_repository.dart';
import '../widgets/book_card.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final BookRepository repository;
  final Future<List<Book>> booksFuture;
  final VoidCallback onReload;

  const HomeScreen({
    super.key,
    required this.repository,
    required this.booksFuture,
    required this.onReload,
  });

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
    await widget.repository.update(updated);
    if (!mounted) return;
    setState(() => _selectedBook = updated);
    widget.onReload();
    _showMessage('Изменения сохранены');
  }

  Future<void> _deleteBook(Book book) async {
    if (book.dbId == null) return;
    await widget.repository.delete(book.dbId!);
    if (!mounted) return;
    if (_selectedBook?.dbId == book.dbId) {
      setState(() => _selectedBook = null);
    }
    widget.onReload();
    _showMessage(
      '«${book.title}» удалена',
      action: SnackBarAction(
        label: 'Отменить',
        onPressed: () async {
          await widget.repository.insert(book.copyWith(dbId: null));
          widget.onReload();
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
    await widget.repository.insert(created);
    if (!mounted) return;
    widget.onReload();
    _showMessage('Книга «${created.title}» добавлена');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<Book>>(
          future: widget.booksFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Ошибка загрузки каталога: ${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: widget.onReload,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Повторить'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final books = snapshot.data ?? [];
            if (books.isEmpty) {
              return const Center(child: Text('Каталог пуст'));
            }

            return LayoutBuilder(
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
                        onBookUpdated: (updated) => _updateBook(updated),
                      ),
                    ),
                  ],
                );
              },
            );
          },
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
