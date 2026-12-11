import 'package:flutter/material.dart';
import '../models/agent_task.dart';

class TaskTile extends StatelessWidget {
  final AgentTask task;
  const TaskTile({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final done = task.status == 'completed';
    final failed = task.status == 'failed';
    final color = done ? const Color(0xFF72D6C1) : failed ? Colors.redAccent : const Color(0xFFFFC078);
    final label = switch (task.status) {
      'queued' => 'В очереди',
      'running' => 'Выполняется',
      'completed' => 'Готово',
      'failed' => 'Ошибка',
      _ => task.status,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF141B2A), borderRadius: BorderRadius.circular(16)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(width: 38, height: 38, decoration: BoxDecoration(color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)), child: Icon(done ? Icons.check : failed ? Icons.error_outline : Icons.smart_toy_outlined, color: color, size: 19)),
        const SizedBox(width: 11),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(task.title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(task.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white54)),
          if (task.result != null && task.result!.isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(task.result!, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ])),
        const SizedBox(width: 8),
        Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.bold)),
      ]),
    );
  }
}
