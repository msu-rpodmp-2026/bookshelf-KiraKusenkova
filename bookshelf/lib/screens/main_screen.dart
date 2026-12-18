// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app_routes.dart';
import '../models/book.dart';
import '../repositories/book_repository.dart';
import '../repositories/sqflite_book_repository.dart';
import '../services/migration_service.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'stats_screen.dart';
import 'performance_screen.dart';

class MainScreen extends StatefulWidget {
  final VoidCallback? onToggleTheme;
  final BookRepository? repo;

  const MainScreen({
    super.key,
    this.onToggleTheme,
    this.repo,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;
  late final BookRepository _repo;
  late Future<List<Book>> _booksFuture;

  @override
  void initState() {
    super.initState();
    _repo = widget.repo ?? SqfliteBookRepository();
    _booksFuture = _initAndLoad();
  }

  Future<List<Book>> _initAndLoad() async {
    await MigrationService.migrateIfNeeded(_repo);
    return _repo.findAll();
  }

  void _reload() {
    setState(() {
      _booksFuture = _repo.findAll();
    });
  }

  void _showSnack(String text) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    const titles = ['Библиотека', 'Поиск', 'Статистика'];

    return FutureBuilder<List<Book>>(
      future: _booksFuture,
      builder: (context, snapshot) {
        final books = snapshot.data ?? [];

        final screens = [
          HomeScreen(
            repository: _repo,
            booksFuture: _booksFuture,
            onReload: _reload,
          ),
          SearchScreen(
            onAddBook: (book) async {
              await _repo.insert(book);
              _reload();
              if (mounted) {
                _showSnack('«${book.title}» добавлена в библиотеку');
              }
            },
          ),
          StatsScreen(books: books),
        ];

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
                        style: textTheme.titleLarge?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        'Книг в каталоге: ${books.length}',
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
                    _showSnack(
                      'Миграция из library.json выполнена автоматически',
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.file_download),
                  title: const Text('Экспорт из файла'),
                  onTap: () {
                    Navigator.of(context).pop();
                    _showSnack('Экспорт из файла будет доступен позже');
                  },
                ),
                if (widget.onToggleTheme != null)
                  SwitchListTile(
                    secondary:
                        Icon(isDark ? Icons.dark_mode : Icons.light_mode),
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
                ListTile(
                  leading: const Icon(Icons.speed),
                  title: const Text('Изоляты и производительность'),
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PerformanceScreen(
                          repository: _repo,
                          onCatalogChanged: _reload,
                        ),
                      ),
                    );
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
      },
    );
  }

  @override
  void dispose() {
    _repo.close();
    super.dispose();
  }
}
