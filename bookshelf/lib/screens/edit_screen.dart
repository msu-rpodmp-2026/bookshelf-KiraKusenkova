// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../models/book.dart';
import 'package:flutter/services.dart';
import '../models/reading_status.dart';
import '../widgets/rating_stars.dart';

class EditScreen extends StatefulWidget {
  final Book? book;

  const EditScreen({super.key, this.book});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _authorCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _pagesCtrl;
  late final TextEditingController _genresCtrl;
  late final TextEditingController _notesCtrl;
  late ReadingStatus _status;
  late int _rating;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    _titleCtrl = TextEditingController(text: b?.title ?? '');
    _authorCtrl = TextEditingController(text: b?.author ?? '');
    _yearCtrl = TextEditingController(text: '${b?.year ?? ''}');
    _pagesCtrl = TextEditingController(text: '${b?.pages ?? ''}');
    _genresCtrl = TextEditingController(text: b?.genres.join(', ') ?? '');
    _notesCtrl = TextEditingController(text: b?.notes ?? '');
    _rating = (b?.rating ?? 0).round();
    _status = b?.status ?? ReadingStatus.planned;
  }

  Book _buildBook() {
    final title = _titleCtrl.text.trim();
    final author = _authorCtrl.text.trim();
    final year = int.tryParse(_yearCtrl.text.trim()) ?? DateTime.now().year;
    final pages = int.tryParse(_pagesCtrl.text.trim()) ?? 100;
    final genres = _genresCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet();
    final notesText = _notesCtrl.text.trim();
    final notes = notesText.isEmpty ? null : notesText;
    final ratingValue = _rating == 0 ? null : _rating.toDouble();

    return widget.book != null
        ? widget.book!.copyWith(
            title: title,
            author: author,
            year: year,
            pages: pages,
            genres: genres,
            status: _status,
            rating: ratingValue,
            notes: notes,
            clearNotes: notes == null,
          )
        : Book(
            title: title,
            author: author,
            year: year,
            pages: pages,
            genres: genres,
            status: _status,
            rating: ratingValue,
            notes: notes,
          );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final book = _buildBook();
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      Navigator.of(context).pop(book);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.book == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'Новая книга' : 'Редактирование'),
        actions: [
          IconButton(
            onPressed: _saving ? null : _save,
            tooltip: 'Сохранить',
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
          ),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextFormField(
                controller: _titleCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Название *'),
                validator: (v) {
                  final s = v?.trim() ?? '';
                  if (s.isEmpty) return 'Введите название книги';
                  if (s.length < 2) return 'Минимум 2 символа';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _authorCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Автор *'),
                validator: (v) =>
                    (v?.trim() ?? '').isEmpty ? 'Укажите автора' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _yearCtrl,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                decoration: const InputDecoration(labelText: 'Год издания *'),
                validator: (v) {
                  if (v == null || v.isEmpty) return 'Введите год издания';
                  final year = int.tryParse(v);
                  final maxYear = DateTime.now().year + 1;
                  if (year == null) return 'Введите число';
                  if (year < 1450 || year > maxYear) {
                    return 'Год должен быть от 1450 до $maxYear';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pagesCtrl,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                decoration:
                    const InputDecoration(labelText: 'Объём (страниц) *'),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Укажите количество страниц';
                  }
                  final pages = int.tryParse(v);
                  if (pages == null) return 'Введите число';
                  if (pages <= 0 || pages > 10000) {
                    return 'Объём должен быть от 1 до 10 000';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _genresCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Жанры',
                  hintText: 'Через запятую',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ReadingStatus>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Статус чтения'),
                items: ReadingStatus.values
                    .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.label)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _status = v);
                },
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text('Оценка:',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(width: 12),
                  RatingStars(
                    rating: _rating.toDouble(),
                    onChanged: (v) => setState(() => _rating = v.round()),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 3,
                maxLength: 500,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Заметки',
                  alignLabelWithHint: true,
                ),
                validator: (v) => (v != null && v.length > 500)
                    ? 'Не более 500 символов'
                    : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Сохранить'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _yearCtrl.dispose();
    _pagesCtrl.dispose();
    _genresCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }
}
