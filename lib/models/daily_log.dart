class DailyLog {
  final int id;
  final int steps;
  final int calories;
  final DateTime createdAt;

  DailyLog({required this.id, required this.steps, required this.calories, required this.createdAt});

  factory DailyLog.fromJson(Map<String, dynamic> map) => DailyLog(
    id: map['id'],
    steps: map['steps'] ?? 0,
    calories: map['calories'] ?? 0,
    createdAt: DateTime.parse(map['created_at']),
  );
}