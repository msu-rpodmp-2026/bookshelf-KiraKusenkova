//ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../models/book.dart';
import '../models/library.dart';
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
  bool _reordering = false;

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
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

  Future<bool?> _confirmDelete(Book book) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить книгу?'),
        content: Text('Вы действительно хотите удалить «${book.title}»?'),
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
  }

  void _removeWithUndo(Book book, int index) {
    setState(() {
      widget.library.remove(book);
      if (_selectedBook == book) _selectedBook = null;
    });
    widget.onChanged();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('«${book.title}» удалена'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Отменить',
            onPressed: () {
              setState(() {
                widget.library.insert(index, book);
              });
              widget.onChanged();
            },
          ),
        ),
      );
  }

  Future<void> _openDetail(Book book) async {
    final result = await Navigator.of(context)
        .pushNamed<Object?>(AppRoutes.detail, arguments: book);

    if (!mounted) return;

    switch (result) {
      case Book updated:
        _updateBook(book, updated);
      case 'deleted':
        final idx = widget.library.items.indexOf(book);
        if (idx != -1) {
          _removeWithUndo(book, idx);
        }
    }
  }

  Future<void> _addBook() async {
    final created = await Navigator.of(context).pushNamed<Book>(AppRoutes.edit);
    if (!mounted || created == null) return;
    widget.library.add(created);
    widget.onChanged();
    _showMessage('Книга «${created.title}» добавлена');
  }

  Widget _buildBookList({required bool isWide}) {
    final books = widget.library.items;
    final colors = Theme.of(context).colorScheme;

    if (books.isEmpty) {
      return const Center(child: Text('Каталог пуст'));
    }

    if (_reordering) {
      return ReorderableListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        itemCount: books.length,
        onReorder: (oldIndex, newIndex) {
          setState(() {
            widget.library.reorder(oldIndex, newIndex);
          });
          widget.onChanged();
        },
        itemBuilder: (context, index) {
          final book = books[index];
          return BookCard(
            key: ValueKey(book.id),
            book: book,
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      itemCount: books.length,
      itemBuilder: (context, index) {
        final book = books[index];
        return Dismissible(
          key: ValueKey(book.id),
          direction: DismissDirection.endToStart,
          background: Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
              color: colors.error,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.delete, color: colors.onError),
          ),
          confirmDismiss: (_) => _confirmDelete(book),
          onDismissed: (_) => _removeWithUndo(book, index),
          child: BookCard(
            book: book,
            onTap: () => isWide
                ? setState(() => _selectedBook = book)
                : _openDetail(book),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final books = widget.library.items;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  FilterChip(
                    avatar: Icon(
                      _reordering ? Icons.check : Icons.swap_vert,
                      size: 18,
                    ),
                    label: Text(
                      _reordering ? 'Готово' : 'Порядок списка',
                    ),
                    selected: _reordering,
                    onSelected: (v) => setState(() => _reordering = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 700;

                  if (!isWide) {
                    return _buildBookList(isWide: false);
                  }

                  if (books.isEmpty) {
                    return const Center(child: Text('Каталог пуст'));
                  }

                  final selected =
                      _selectedBook != null && books.contains(_selectedBook)
                          ? books.firstWhere(
                              (b) => identical(b, _selectedBook),
                              orElse: () => _selectedBook!,
                            )
                          : books.first;

                  return Row(
                    children: [
                      SizedBox(
                        width: 320,
                        child: _buildBookList(isWide: true),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(
                        child: DetailScreen(
                          book: selected,
                          showAppBar: false,
                          onBookUpdated: (updated) =>
                              _updateBook(selected, updated),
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
        onPressed: _addBook,
        child: const Icon(Icons.add),
      ),
    );
  }
}
