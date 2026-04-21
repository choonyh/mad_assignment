class AppUser {
  final String id;
  final String email;
  final String name;
  final String? gender;
  final int? age;
  final double? height;
  final int? dailyCalorieGoal;

  AppUser({
    required this.id,
    required this.email,
    required this.name,
    this.gender,
    this.age,
    this.height,
    this.dailyCalorieGoal,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'],
      email: json['email'] ?? '',
      name: json['name'] ?? 'User',
      gender: json['gender'],
      age: json['age'],
      height: json['height_cm']?.toDouble(),
      dailyCalorieGoal: json['daily_calorie_goal'],
    );
  }
}