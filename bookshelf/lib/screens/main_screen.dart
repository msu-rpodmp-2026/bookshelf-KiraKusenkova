// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../models/book.dart';
import '../models/library.dart';
import '../models/paper_book.dart';
import '../models/reading_status.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'stats_screen.dart';

class MainScreen extends StatefulWidget {
  final VoidCallback? onToggleTheme;

  const MainScreen({super.key, this.onToggleTheme});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;
  final Library<Book> _library = Library<Book>();

  @override
  void initState() {
    super.initState();
    _library.add(PaperBook(
      title: 'Война и мир',
      author: 'Л. Толстой',
      shelf: 'A-1',
      year: 1869,
      pages: 1274,
      genres: {'Классика'},
      status: ReadingStatus.planned,
    ));
    _library.add(PaperBook(
      title: 'Книга, которой нет',
      author: 'Алекс Новак',
      shelf: 'B-2',
      year: 2015,
      pages: 178,
      genres: {'Нон-фикшен'},
      status: ReadingStatus.finished,
    ));

    _library.addAll(
      List.generate(
        5000,
        (i) => Book(
          id: 'gen_$i',
          title: 'Книга №${i + 1}',
          author: 'Автор ${(i % 50) + 1}',
          year: 1970 + (i % 55),
          pages: 150 + (i % 400),
          status: ReadingStatus.values[i % ReadingStatus.values.length],
        ),
      ),
    );
  }

  void _refresh() => setState(() => {});

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final screens = [
      HomeScreen(library: _library, onChanged: _refresh),
      SearchScreen(
        onAddBook: (book) {
          _library.add(book);
          _refresh();
          _showSnack('«${book.title}» добавлена в библиотеку');
        },
      ),
      StatsScreen(books: _library.items),
    ];

    const titles = ['Библиотека', 'Поиск', 'Статистика'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          if (widget.onToggleTheme != null)
            IconButton(
              icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
              tooltip: isDark ? 'Светлая тема' : 'Тёмная тема',
              onPressed: widget.onToggleTheme,
            ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(color: colors.primaryContainer),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(
                    Icons.auto_stories,
                    size: 36,
                    color: colors.onPrimaryContainer,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Bookshelf',
                    style: textTheme.titleLarge?.copyWith(),
                  ),
                  Text(
                    'Книг в каталоге: ${_library.count}',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.file_upload),
              title: const Text('Импорт из файла'),
              onTap: () {
                Navigator.of(context).pop();
                _showSnack('Импорт из файла будет доступен позже');
              },
            ),
            ListTile(
              leading: const Icon(Icons.file_upload),
              title: const Text('Экспорт из файла'),
              onTap: () {
                Navigator.of(context).pop();
                _showSnack('Экспорт из файла будет доступен позже');
              },
            ),
            if (widget.onToggleTheme != null)
              SwitchListTile(
                secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                title: const Text('Тёмная тема'),
                value: isDark,
                onChanged: (_) {
                  Navigator.of(context).pop();
                  widget.onToggleTheme!();
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('О программе'),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamed(AppRoutes.about);
              },
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _index,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.library_books),
            label: 'Библиотека',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            label: 'Поиск',
          ),
          NavigationDestination(
            icon: Icon(Icons.insights),
            label: 'Статистика',
          ),
        ],
      ),
    );
  }
}
