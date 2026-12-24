//ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../repositories/book_repository.dart';
import '../services/import_service.dart';

int heavyComputationIsolate(int iterations) {
  var sum = 0;
  for (var i = 0; i < iterations; i++) {
    sum += i % 7;
  }
  return sum;
}

class PerformanceScreen extends StatefulWidget {
  final BookRepository repository;
  final VoidCallback onCatalogChanged;

  const PerformanceScreen({
    super.key,
    required this.repository,
    required this.onCatalogChanged,
  });

  @override
  State<PerformanceScreen> createState() => _PerformanceScreenState();
}

class _PerformanceScreenState extends State<PerformanceScreen> {
  static const _iterations = 300000000;
  final _importService = ImportService();

  String _status = 'Нажмите одну из кнопок для проверки плавности UI';
  bool _importing = false;
  String _importReport =
      'Сгенерирует 20 000 записей (10 повреждённых) и сохранит в SQLite';

  int _heavyComputation() {
    var sum = 0;
    for (var i = 0; i < _iterations; i++) {
      sum += i % 7;
    }
    return sum;
  }

  Future<int> _heavyComputationAsync() async {
    return _heavyComputation();
  }

  void _runSync() {
    final sw = Stopwatch()..start();
    final res = _heavyComputation();
    sw.stop();
    setState(() {
      _status =
          'Синхронно (индикатор замирал): сумма = $res за ${sw.elapsedMilliseconds} мс';
    });
  }

  Future<void> _runAsync() async {
    final sw = Stopwatch()..start();
    final res = await _heavyComputationAsync();
    sw.stop();
    if (!mounted) return;
    setState(() {
      _status =
          'async/await (индикатор всё равно замирал): сумма = $res за ${sw.elapsedMilliseconds} мс';
    });
  }

  Future<void> _runIsolate() async {
    setState(() => _status = 'Вычисление в изоляте...');
    final sw = Stopwatch()..start();
    final res = await compute(heavyComputationIsolate, _iterations);
    sw.stop();
    if (!mounted) return;
    setState(() {
      _status =
          'Изолят compute (индикатор не замирал): сумма = $res за ${sw.elapsedMilliseconds} мс';
    });
  }

  Future<void> _runImport({required bool useIsolate}) async {
    setState(() {
      _importing = true;
      _importReport = 'Подготовка и разбор 20 000 записей...';
    });

    try {
      await Future<void>.delayed(const Duration(milliseconds: 50));

      late final ImportResult result;
      if (kIsWeb) {
        final rawJson = ImportService.generateSampleCatalogJson(
          count: 20000,
          corruptedCount: 10,
        );

        result = useIsolate
            ? await _importService.importFromRawIsolate(rawJson)
            : await _importService.importOnMainThread(rawJson);
      } else {
        final filePath = await _importService.prepareSampleFile(
          count: 20000,
          corruptedCount: 10,
        );
        result = useIsolate
            ? await _importService.importFromFile(filePath)
            : await _importService.importOnMainThread(
                await File(filePath).readAsString(),
              );
      }

      final dbSw = Stopwatch()..start();
      await widget.repository.insertAll(result.books);
      dbSw.stop();

      if (!mounted) return;
      widget.onCatalogChanged();

      final modeName = useIsolate ? 'В изоляте (compute)' : 'В потоке UI';
      setState(() {
        _importReport = '$modeName:\n'
            '• Разбор JSON и сортировка: ${result.elapsedMs} мс\n'
            '• Пакетная вставка в SQLite: ${dbSw.elapsedMilliseconds} мс\n'
            '• Загружено: ${result.books.length}, пропущено: ${result.skipped}';
      });

      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Загружено: ${result.books.length}, пропущено: ${result.skipped}',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _runExport() async {
    setState(() => _importing = true);
    try {
      final books = await widget.repository.findAll();
      final sw = Stopwatch()..start();
      if (kIsWeb) {
        await compute(
          (List<Map<String, dynamic>> m) => m.length,
          books.map((b) => b.toJson()).toList(),
        );
      } else {
        final dir = await getApplicationDocumentsDirectory();
        final path = p.join(dir.path, 'export_catalog.json');
        await _importService.exportToFile(path, books);
      }
      sw.stop();
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Экспортировано ${books.length} книг за ${sw.elapsedMilliseconds} мс',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Проверка отзывчивости UI')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Наблюдение замирания интерфейса',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 20),
                  const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: 20),
                  Text(_status, style: textTheme.bodyMedium),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton(
                        onPressed: _runSync,
                        child: const Text('Синхронно (UI)'),
                      ),
                      OutlinedButton(
                        onPressed: _runAsync,
                        child: const Text('async / await'),
                      ),
                      FilledButton.tonal(
                        onPressed: _runIsolate,
                        child: const Text('Изолят (compute)'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Импорт и экспорт каталога (20 000 записей)',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  if (_importing) ...[
                    const Center(child: CircularProgressIndicator()),
                    const SizedBox(height: 12),
                  ],
                  Text(_importReport, style: textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _importing
                            ? null
                            : () => _runImport(useIsolate: false),
                        child: const Text('Импорт в UI'),
                      ),
                      FilledButton(
                        onPressed: _importing
                            ? null
                            : () => _runImport(useIsolate: true),
                        child: const Text('Импорт в изоляте'),
                      ),
                      FilledButton.tonal(
                        onPressed: _importing ? null : _runExport,
                        child: const Text('Экспорт JSON'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
