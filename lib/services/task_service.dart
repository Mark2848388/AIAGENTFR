import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/agent_task.dart';

class TaskService {
  bool get configured {
    try { return Supabase.instance.client.auth.currentSession != null; }
    catch (_) { return false; }
  }

  SupabaseClient? get _client {
    try { return Supabase.instance.client; } catch (_) { return null; }
  }

  Future<List<AgentTask>> loadTasks() async {
    final client = _client;
    if (client == null) return [];
    final rows = await client.from('agent_tasks').select().order('created_at', ascending: false).limit(50);
    return (rows as List).map((e) => AgentTask.fromMap(e)).toList();
  }

  Future<void> createTask({required String title, required String description}) async {
    final client = _client;
    if (client == null) throw Exception('Сначала настрой Supabase в README.md');
    if (client.auth.currentUser == null) {
      await client.auth.signInAnonymously();
    }
    final response = await client.functions.invoke(
      'enqueue-task',
      body: {'title': title, 'description': description},
    );
    if (response.status < 200 || response.status >= 300) {
      throw Exception('Не удалось добавить задачу: ${response.data}');
    }
  }

  Stream<List<AgentTask>> watchTasks() {
    final client = _client;
    if (client == null) return const Stream.empty();
    return client.from('agent_tasks').stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.take(50).map(AgentTask.fromMap).toList());
  }
}
