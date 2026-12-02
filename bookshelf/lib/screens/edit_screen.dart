// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import '../models/book.dart';
import '../models/reading_status.dart';

class EditScreen extends StatefulWidget {
  final Book? book;

  const EditScreen({super.key, this.book});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _authorCtrl;
  late final TextEditingController _yearCtrl;
  late final TextEditingController _pagesCtrl;
  late ReadingStatus _status;

  @override
  void initState() {
    super.initState();
    final b = widget.book;
    _titleCtrl = TextEditingController(text: b?.title ?? '');
    _authorCtrl = TextEditingController(text: b?.author ?? '');
    _yearCtrl = TextEditingController(text: '${b?.year ?? 2024}');
    _pagesCtrl = TextEditingController(text: '${b?.pages ?? 100}');
    _status = b?.status ?? ReadingStatus.planned;
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    final author = _authorCtrl.text.trim();
    if (title.isEmpty || author.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заполните название и автора')),
      );
      return;
    }

    final year = int.tryParse(_yearCtrl.text) ?? 2024;
    final pages = int.tryParse(_pagesCtrl.text) ?? 100;

    final result = widget.book != null
        ? widget.book!.copyWith(
            title: title,
            author: author,
            year: year,
            pages: pages,
            status: _status,
          )
        : Book(
            title: title,
            author: author,
            year: year,
            pages: pages,
            status: _status,
          );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.book == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isNew ? 'Новая книга' : 'Редактирование'),
        actions: [
          IconButton(
            onPressed: _save,
            tooltip: 'Сохранить',
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _authorCtrl,
            decoration: const InputDecoration(labelText: 'Автор'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _pagesCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Колличество страниц'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<ReadingStatus>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Статус чтения'),
            items: ReadingStatus.values
                .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _status = v);
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _yearCtrl.dispose();
    _pagesCtrl.dispose();
    super.dispose();
  }
}
