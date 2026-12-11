import 'dart:async';
import 'package:flutter/material.dart';
import '../models/agent_task.dart';
import '../services/task_service.dart';
import '../widgets/city_view.dart';
import '../widgets/task_tile.dart';
import 'new_task_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final service = TaskService();
  List<AgentTask> tasks = [];
  bool loading = false;
  String? error;
  StreamSubscription<List<AgentTask>>? sub;

  @override
  void initState() {
    super.initState();
    refresh();
    sub = service.watchTasks().listen((items) {
      if (mounted) setState(() => tasks = items);
    }, onError: (_) {});
  }

  @override
  void dispose() { sub?.cancel(); super.dispose(); }

  Future<void> refresh() async {
    setState(() { loading = true; error = null; });
    try {
      final result = await service.loadTasks();
      if (mounted) setState(() => tasks = result);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  int count(String status) => tasks.where((t) => t.status == status).length;

  @override
  Widget build(BuildContext context) {
    final active = tasks.where((t) => t.isActive).length;
    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('AGENT CITY', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: 2)),
          Text('Центр управления', style: TextStyle(fontSize: 11, color: Colors.white54)),
        ]),
        actions: [
          IconButton(onPressed: refresh, icon: const Icon(Icons.refresh_rounded)),
          IconButton(onPressed: () => _showSettings(context), icon: const Icon(Icons.tune_rounded)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const NewTaskScreen()));
          if (created == true) refresh();
        },
        icon: const Icon(Icons.add),
        label: const Text('Новая задача'),
      ),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            const CityView(),
            const SizedBox(height: 18),
            Row(children: [
              _metric('АГЕНТЫ', '06', Icons.smart_toy_outlined),
              const SizedBox(width: 8),
              _metric('В РАБОТЕ', '$active', Icons.bolt_rounded),
              const SizedBox(width: 8),
              _metric('ГОТОВО', '${count('completed')}', Icons.check_circle_outline),
            ]),
            const SizedBox(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Команды агентов', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text('6 подразделений', style: TextStyle(color: Colors.white.withValues(alpha: .45), fontSize: 11)),
            ]),
            const SizedBox(height: 10),
            _agents(),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Очередь задач', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              TextButton(onPressed: refresh, child: const Text('Обновить')),
            ]),
            if (error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.red.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
                child: Text('Подключение: $error', style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
              ),
            if (loading && tasks.isEmpty) const Center(child: Padding(
              padding: EdgeInsets.all(24), child: CircularProgressIndicator(),
            )),
            if (!loading && tasks.isEmpty) _empty(),
            ...tasks.map((task) => TaskTile(task: task)),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value, IconData icon) => Expanded(child: Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 10),
    decoration: BoxDecoration(color: const Color(0xFF141B2A), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: .05))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 17, color: const Color(0xFF72D6C1)),
      const SizedBox(height: 8),
      Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
      Text(label, style: const TextStyle(fontSize: 9, color: Colors.white54, letterSpacing: 1)),
    ]),
  ));

  Widget _agents() {
    const items = [
      ('DEV', 'Разработка', Icons.code_rounded, Color(0xFF72D6C1)),
      ('DB', 'Базы данных', Icons.storage_rounded, Color(0xFF8A9BFF)),
      ('OPS', 'DevOps', Icons.cloud_upload_outlined, Color(0xFFFFC078)),
      ('ZIP', 'Архивы', Icons.folder_zip_outlined, Color(0xFFC69BFF)),
      ('QA', 'Тестирование', Icons.verified_outlined, Color(0xFF79B9FF)),
      ('AI', 'Аналитика', Icons.psychology_outlined, Color(0xFFFF91B5)),
    ];
    return GridView.count(
      crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.45, crossAxisSpacing: 8, mainAxisSpacing: 8,
      children: items.map((e) => Container(
        decoration: BoxDecoration(color: const Color(0xFF141B2A), borderRadius: BorderRadius.circular(15), border: Border.all(color: e.$4.withValues(alpha: .16))),
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Icon(e.$3, color: e.$4, size: 20),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.$1, style: TextStyle(color: e.$4, fontWeight: FontWeight.bold, fontSize: 10)),
            Text(e.$2, style: const TextStyle(fontSize: 10, color: Colors.white70)),
          ]),
        ]),
      )).toList(),
    );
  }

  Widget _empty() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(color: const Color(0xFF141B2A), borderRadius: BorderRadius.circular(18)),
    child: const Column(children: [
      Icon(Icons.inbox_outlined, size: 32, color: Colors.white38),
      SizedBox(height: 8),
      Text('Пока нет задач', style: TextStyle(fontWeight: FontWeight.bold)),
      SizedBox(height: 4),
      Text('Создай первое поручение — город начнёт работу.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
    ]),
  );

  void _showSettings(BuildContext context) {
    showModalBottomSheet(context: context, backgroundColor: const Color(0xFF141B2A), builder: (_) => const Padding(
      padding: EdgeInsets.all(22),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Настройки подключения', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        SizedBox(height: 10),
        Text('Добавь SUPABASE_URL и SUPABASE_ANON_KEY через --dart-define. Секреты модели и GitHub хранятся только в GitHub Actions Secrets.', style: TextStyle(color: Colors.white70, height: 1.5)),
        SizedBox(height: 12),
      ]),
    ));
  }
}
