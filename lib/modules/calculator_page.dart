import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/bmi_entry.dart';

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final _w = TextEditingController();
  final _h = TextEditingController();
  final _age = TextEditingController();
  final supabase = Supabase.instance.client;

  String _gender = 'male';
  double _activityMultiplier = 1.2;
  final Map<String, double> _activityLevels = {
    'Sedentary (Little/No exercise)': 1.2,
    'Lightly Active (1-3 days/week)': 1.375,
    'Moderately Active (3-5 days/week)': 1.55,
    'Very Active (6-7 days/week)': 1.725,
  };

  List<BmiEntry> _history = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchHistory();
  }

  Map<String, dynamic> _getBMICategory(double bmi) {
    if (bmi < 18.5) return {'label': 'Underweight', 'color': Colors.lightBlue};
    if (bmi < 25.0) return {'label': 'Normal', 'color': Colors.green};
    if (bmi < 30.0) return {'label': 'Overweight', 'color': Colors.orange};
    return {'label': 'Obese', 'color': Colors.red};
  }

  Future<void> _fetchHistory() async {
    setState(() => _isLoading = true);
    try {
      final data = await supabase
          .from('bmi_history')
          .select()
          .eq('user_id', supabase.auth.currentUser!.id)
          .order('created_at', ascending: true);

      if (!mounted) return; // Guard
      setState(() {
        _history = data.map((json) => BmiEntry.fromJson(json)).toList();
      });
    } catch (e) {
      debugPrint("Fetch error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildChart() {
    if (_history.length < 2) {
      return const SizedBox(
        height: 180,
        child: Center(
          child: Text(
            "Add 2+ entries to view trends",
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Container(
      height: 200,
      padding: const EdgeInsets.fromLTRB(10, 20, 20, 10),
      child: LineChart(
        LineChartData(
          gridData: const FlGridData(show: false),
          titlesData: const FlTitlesData(show: false),
          borderData: FlBorderData(
            show: true,
            border: Border.all(color: Colors.grey.shade300),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: _history
                  .asMap()
                  .entries
                  .map((e) => FlSpot(e.key.toDouble(), e.value.bmi))
                  .toList(),
              isCurved: true,
              color: Colors.blue,
              barWidth: 4,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: Colors.blue.withValues(alpha: 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _calculateAndSave() async {
    if (_w.text.isEmpty || _h.text.isEmpty || _age.text.isEmpty) return;

    double weight = double.parse(_w.text);
    double height = double.parse(_h.text);
    int age = int.parse(_age.text);

    double bmi = weight / ((height / 100) * (height / 100));
    double bmr = (10 * weight) + (6.25 * height) - (5 * age);
    _gender == 'male' ? bmr += 5 : bmr -= 161;
    int calorieTarget = (bmr * _activityMultiplier).round();

    try {
      final response = await supabase.from('bmi_history').insert({
        'user_id': supabase.auth.currentUser!.id,
        'weight': weight,
        'height': height,
        'bmi': bmi,
        'calorie_target': calorieTarget,
      }).select();

      if (!mounted) return; // Guard
      setState(() {
        _history.add(BmiEntry.fromJson(response.first));
        _w.clear();
        _h.clear();
        _age.clear();
      });
    } catch (e) {
      debugPrint("Save error: $e");
    }
  }

  Future<void> _deleteEntry(int id, int index) async {
    await supabase.from('bmi_history').delete().eq('id', id);
    if (!mounted) return; // Guard
    setState(() => _history.removeAt(index));
  }

  void _showEditDialog(BmiEntry entry, int index) {
    final wController = TextEditingController(text: entry.weight.toString());
    final hController = TextEditingController(text: entry.height.toString());
    final ageController = TextEditingController(text: "25");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit Entry Details"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: wController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Weight (kg)"),
              ),
              TextField(
                controller: hController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Height (cm)"),
              ),
              TextField(
                controller: ageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Age"),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              double newW = double.parse(wController.text);
              double newH = double.parse(hController.text);
              int newAge = int.parse(ageController.text);
              double newBmi = newW / ((newH / 100) * (newH / 100));
              double bmr = (10 * newW) + (6.25 * newH) - (5 * newAge);
              _gender == 'male' ? bmr += 5 : bmr -= 161;
              int newCalorieTarget = (bmr * _activityMultiplier).round();

              await supabase
                  .from('bmi_history')
                  .update({
                    'weight': newW,
                    'height': newH,
                    'bmi': newBmi,
                    'calorie_target': newCalorieTarget,
                  })
                  .eq('id', entry.id);

              if (!mounted) return; // Guard
              setState(() {
                _history[index] = BmiEntry(
                  id: entry.id,
                  weight: newW,
                  height: newH,
                  bmi: newBmi,
                  calorieTarget: newCalorieTarget,
                );
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text("Entry updated and recalculated!"),
                ),
              );
            },
            child: const Text("Update All"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Health Calculator")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // FIXED: Using RadioGroup to solve deprecation error
                  RadioGroup<String>(
                    groupValue: _gender,
                    onChanged: (v) => setState(() => _gender = v!),
                    child: Row(
                      children: [
                        const Text("Gender: "),
                        Radio<String>(value: 'male'),
                        const Text("Male"),
                        Radio<String>(value: 'female'),
                        const Text("Female"),
                      ],
                    ),
                  ),
                  TextField(
                    controller: _w,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Weight (kg)"),
                  ),
                  TextField(
                    controller: _h,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Height (cm)"),
                  ),
                  TextField(
                    controller: _age,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Age"),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<double>(
                    initialValue: _activityMultiplier,
                    decoration: const InputDecoration(
                      labelText: "Activity Level",
                    ),
                    items: _activityLevels.entries
                        .map(
                          (e) => DropdownMenuItem(
                            value: e.value,
                            child: Text(e.key),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _activityMultiplier = v!),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _calculateAndSave,
                    child: const Text("Calculate & Save"),
                  ),

                  const Divider(height: 40),
                  const Text(
                    "BMI Trend Graph",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  _buildChart(),

                  const Divider(height: 40),
                  const Text(
                    "History & Categories",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _history.length,
                    itemBuilder: (context, i) {
                      final entry = _history[i];
                      final category = _getBMICategory(entry.bmi);
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: category['color'],
                            child: Text(
                              entry.bmi.toStringAsFixed(1),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          title: Text(
                            category['label'],
                            style: TextStyle(
                              color: category['color'],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          subtitle: Text(
                            "${entry.weight}kg | ${entry.calorieTarget} kcal",
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, size: 20),
                                onPressed: () => _showEditDialog(entry, i),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  size: 20,
                                  color: Colors.red,
                                ),
                                onPressed: () => _deleteEntry(entry.id, i),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}
