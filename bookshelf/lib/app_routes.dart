// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'models/book.dart';
import 'screens/about_screen.dart';
import 'screens/detail_screen.dart';
import 'screens/edit_screen.dart';
import 'screens/main_screen.dart';

abstract final class AppRoutes {
  static const main = '/';
  static const detail = '/book';
  static const edit = '/book/edit';
  static const search = '/search';
  static const about = '/about';

  static Route<dynamic>? generate(
    RouteSettings settings, {
    VoidCallback? onToggleTheme,
  }) {
    return switch (settings.name) {
      main => MaterialPageRoute(
          builder: (_) => MainScreen(onToggleTheme: onToggleTheme),
        ),
      detail => settings.arguments is Book
          ? MaterialPageRoute<Object?>(
              builder: (_) => DetailScreen(book: settings.arguments as Book),
              settings: settings,
            )
          : MaterialPageRoute(
              builder: (_) => MainScreen(
                    onToggleTheme: onToggleTheme,
                  )),
      edit => MaterialPageRoute<Book>(
          builder: (_) => EditScreen(book: settings.arguments as Book?),
          fullscreenDialog: true),
      about => MaterialPageRoute(
          builder: (_) => const AboutScreen(),
        ),
      _ => null,
    };
  }
}
