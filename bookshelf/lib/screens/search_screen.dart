// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../models/book.dart';
import '../services/open_library_service.dart';
import '../widgets/book_card.dart';

class SearchScreen extends StatefulWidget {
  final ValueChanged<Book> onAddBook;

  const SearchScreen({super.key, required this.onAddBook});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  final _service = OpenLibraryService();

  List<Book> _results = [];
  bool _loading = false;
  String? _error;

  Future<void> _search() async {
    final query = _controller.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final books = await _service.search(query, limit: 10);
      if (!mounted) return;
      setState(() {
        _results = books;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Ошибка сети: $e';
        _loading = false;
      });
    }
  }

  Future<void> _confirmAdd(Book book) async {
    final add = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Добавить в библиотеку?'),
        content: Text('Добавить "${book.title}"(${book.author})?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Добавить'),
          ),
        ],
      ),
    );

    if (add == true) {
      widget.onAddBook(book);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    hintText: 'Название книги или автор',
                  ),
                  onSubmitted: (_) => _search(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _search,
                child: const Text('Найти'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: _search,
                              child: const Text('Повторить'),
                            ),
                          ],
                        ),
                      )
                    : _results.isEmpty
                        ? const Center(
                            child: Text(
                                'Введите запрос для поиска в Open Library'),
                          )
                        : ListView.builder(
                            itemCount: _results.length,
                            itemBuilder: (context, i) => BookCard(
                              book: _results[i],
                              onTap: () => _confirmAdd(_results[i]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
