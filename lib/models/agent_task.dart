class AgentTask {
  final String id;
  final String title;
  final String description;
  final String status;
  final String? result;
  final DateTime createdAt;

  const AgentTask({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    this.result,
    required this.createdAt,
  });

  factory AgentTask.fromMap(Map<String, dynamic> map) => AgentTask(
    id: map['id'].toString(),
    title: map['title'] as String? ?? 'Без названия',
    description: map['description'] as String? ?? '',
    status: map['status'] as String? ?? 'queued',
    result: map['result'] as String?,
    createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
  );

  bool get isActive => status == 'queued' || status == 'running';
}
