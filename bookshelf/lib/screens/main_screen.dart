// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../app_routes.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'stats_screen.dart';
import 'performance_screen.dart';
import 'package:provider/provider.dart';
import '../state/library_model.dart';
import '../state/settings_model.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;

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

    final screens = [
      const HomeScreen(),
      SearchScreen(
        onAddBook: (book) async {
          await context.read<LibraryModel>().add(book);
          if (mounted) {
            _showSnack('«${book.title}» добавлена в библиотеку');
          }
        },
      ),
      const StatsScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_index]),
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            tooltip: isDark ? 'Светлая тема' : 'Тёмная тема',
            onPressed: () => context.read<SettingsModel>().toggleTheme(isDark),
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
                  Selector<LibraryModel, int>(
                    selector: (_, model) => model.total,
                    builder: (_, total, __) => Text(
                      'Книг в каталоге: $total',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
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
                _showSnack('Миграция из library.json выполнена автоматически');
              },
            ),
            ListTile(
              leading: const Icon(Icons.file_download),
              title: const Text('Экспорт из файла'),
              onTap: () {
                Navigator.of(context).pop();
                _showSnack('Экспорт доступен в разделе производительности');
              },
            ),
            Consumer<SettingsModel>(
              builder: (context, settings, _) => SwitchListTile(
                secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                title: const Text('Тёмная тема'),
                value: isDark,
                onChanged: (_) {
                  Navigator.of(context).pop();
                  settings.toggleTheme(isDark);
                },
              ),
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
                    builder: (_) => const PerformanceScreen(),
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
  }
}
