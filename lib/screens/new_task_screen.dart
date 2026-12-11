import 'package:flutter/material.dart';
import '../services/task_service.dart';

class NewTaskScreen extends StatefulWidget {
  const NewTaskScreen({super.key});
  @override
  State<NewTaskScreen> createState() => _NewTaskScreenState();
}

class _NewTaskScreenState extends State<NewTaskScreen> {
  final title = TextEditingController();
  final description = TextEditingController();
  final service = TaskService();
  bool busy = false;

  @override
  void dispose() { title.dispose(); description.dispose(); super.dispose(); }

  Future<void> submit() async {
    if (title.text.trim().isEmpty || description.text.trim().isEmpty) return;
    setState(() => busy = true);
    try {
      await service.createTask(title: title.text.trim(), description: description.text.trim());
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Новое поручение')),
    body: ListView(padding: const EdgeInsets.all(18), children: [
      const Text('Что должен сделать город?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Задача попадёт в общую очередь. Фоновый worker заберёт её автоматически.', style: TextStyle(color: Colors.white60)),
      const SizedBox(height: 22),
      _field('Название задачи', title, 'Например: создай Flutter-приложение'),
      const SizedBox(height: 14),
      _field('Подробное описание', description, 'Опиши результат, требования, файлы и куда их сохранить.', lines: 7),
      const SizedBox(height: 22),
      FilledButton.icon(
        onPressed: busy ? null : submit,
        icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.rocket_launch_rounded),
        label: Text(busy ? 'Добавляем...' : 'Отправить в город'),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
      ),
    ]),
  );

  Widget _field(String label, TextEditingController controller, String hint, {int lines = 1}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      TextField(
        controller: controller, maxLines: lines,
        decoration: InputDecoration(
          hintText: hint, hintStyle: const TextStyle(color: Colors.white30, fontSize: 13),
          filled: true, fillColor: const Color(0xFF141B2A),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
        ),
      ),
    ],
  );
}
