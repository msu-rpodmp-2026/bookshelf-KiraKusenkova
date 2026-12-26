// ignore_for_file: deprecated_member_use
import 'dart:ui';
import 'package:flutter/material.dart';
import 'app_routes.dart';
import 'theme/app_theme.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:provider/provider.dart';
import 'repositories/book_repository.dart';
import 'repositories/sqflite_book_repository.dart';
import 'services/migration_service.dart';
import 'state/library_model.dart';
import 'state/settings_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }
  runApp(
    MultiProvider(
      providers: [
        Provider<BookRepository>(
          create: (_) => SqfliteBookRepository(),
          dispose: (_, repo) => repo.close(),
        ),
        ChangeNotifierProvider<LibraryModel>(
          create: (context) {
            final repo = context.read<BookRepository>();
            final model = LibraryModel(repo);
            MigrationService.migrateIfNeeded(repo).then((_) => model.load());
            return model;
          },
        ),
        ChangeNotifierProvider<SettingsModel>(
          create: (_) => SettingsModel()..load(),
        ),
      ],
      child: const BookShelfApp(),
    ),
  );
}

class BookShelfApp extends StatelessWidget {
  const BookShelfApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<SettingsModel>().themeMode;
    return MaterialApp(
      title: 'Bookshelf',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: {PointerDeviceKind.mouse, PointerDeviceKind.touch},
      ),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      initialRoute: AppRoutes.main,
      onGenerateRoute: (settings) => AppRoutes.generate(settings),
      onUnknownRoute: (settings) => MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Ошибка')),
          body: Center(child: Text('Маршрут не найден: ${settings.name}')),
        ),
      ),
    );
  }
}
