class BmiEntry {
  final int id;
  final double weight;
  final double height;
  final double bmi;
  final int calorieTarget;

  BmiEntry({
    required this.id,
    required this.weight,
    required this.height,
    required this.bmi,
    required this.calorieTarget
  });

  factory BmiEntry.fromJson(Map<String, dynamic> map) => BmiEntry(
    id: map['id'],
    weight: (map['weight'] as num).toDouble(),
    height: (map['height'] as num).toDouble(),
    bmi: (map['bmi'] as num).toDouble(),
    calorieTarget: map['calorie_target'] ?? 0,
  );
}