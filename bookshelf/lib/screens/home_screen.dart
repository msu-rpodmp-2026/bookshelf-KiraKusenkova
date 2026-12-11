// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../models/book.dart';
import '../models/library.dart';
import '../models/reading_status.dart';
import '../widgets/book_card.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final Library<Book> library;
  final VoidCallback onChanged;

  const HomeScreen({
    super.key,
    required this.library,
    required this.onChanged,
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

  void _updateBook(Book oldBook, Book updated) {
    final index = widget.library.items.indexWhere((b) => identical(b, oldBook));
    final targetIndex =
        index != -1 ? index : widget.library.items.indexOf(oldBook);
    if (targetIndex != -1) {
      setState(() {
        widget.library.updateAt(targetIndex, updated);
        _selectedBook = updated;
      });
      widget.onChanged();
      _showMessage('Изменения сохранены');
    }
  }

  Future<void> _openDetail(Book book) async {
    final result = await Navigator.of(context)
        .pushNamed<Object?>(AppRoutes.detail, arguments: book);

    if (!mounted) return;

    switch (result) {
      case Book updated:
        _updateBook(book, updated);
      case 'deleted':
        final index =
            widget.library.items.indexWhere((b) => identical(b, book));
        final oldIndex =
            index != -1 ? index : widget.library.items.indexOf(book);
        widget.library.remove(book);
        if (_selectedBook == book) _selectedBook = null;
        widget.onChanged();
        _showMessage(
          '«${book.title}» удалена',
          action: SnackBarAction(
            label: 'Отменить',
            onPressed: () {
              if (oldIndex != -1) {
                widget.library.insert(oldIndex, book);
                widget.onChanged();
              }
            },
          ),
        );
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
    _updateBook(book, book.copyWith(status: selectedStatus));
  }

  Future<void> _addBook() async {
    final created = await Navigator.of(context).pushNamed<Book>(AppRoutes.edit);
    if (!mounted || created == null) return;
    widget.library.add(created);
    widget.onChanged();
    _showMessage('Книга «${created.title}» добавлена');
  }

  @override
  Widget build(BuildContext context) {
    final books = widget.library.items;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;

            if (books.isEmpty) {
              return const Center(child: Text('Каталог пуст'));
            }

            final list = ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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

            final selected =
                _selectedBook != null && books.contains(_selectedBook)
                    ? books.firstWhere(
                        (b) => identical(b, _selectedBook),
                        orElse: () => _selectedBook!,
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
                    onBookUpdated: (updated) => _updateBook(selected, updated),
                  ),
                ),
              ],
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
