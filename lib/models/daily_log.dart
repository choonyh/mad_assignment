class DailyLog {
  final int id;
  final int steps;
  final String date;
  final DateTime createdAt;

  DailyLog({required this.id, required this.steps,required this.date, required this.createdAt});

  factory DailyLog.fromJson(Map<String, dynamic> map) => DailyLog(
    id: map['id'],
    steps: map['steps'] ?? 0,
    date : map['date'],
    createdAt: DateTime.parse(map['created_at']),
  );
}