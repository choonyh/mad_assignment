class Goal {
  final int id;
  final String title;
  final bool isCompleted;
  final String targetValue; // Changed from int to String

  Goal({
    required this.id,
    required this.title,
    required this.isCompleted,
    required this.targetValue,
  });

  factory Goal.fromJson(Map<String, dynamic> map) => Goal(
    id: map['id'],
    title: map['title'] ?? '',
    isCompleted: map['is_completed'] ?? false,
    targetValue: map['target_value']?.toString() ?? '', // Ensure it's treated as a string
  );
}