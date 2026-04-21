import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/goal.dart';

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  final supabase = Supabase.instance.client;
  List<Goal> _goals = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchGoals();
  }

  Future<void> _fetchGoals() async {
    setState(() => _isLoading = true);
    try {
      final data = await supabase.from('goals').select();
      if (!mounted) return;
      setState(() {
        _goals = data.map((json) => Goal.fromJson(json)).toList();
      });
    } catch (e) {
      debugPrint("Error fetching goals: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveGoal({
    int? id,
    required String title,
    required String targetValue,
    int? index,
  }) async {
    try {
      if (id == null) {
        final response = await supabase.from('goals').insert({
          'user_id': supabase.auth.currentUser!.id,
          'title': title,
          'target_value': targetValue, // Saving as text
          'is_completed': false,
        }).select();

        if (!mounted) return;
        setState(() => _goals.add(Goal.fromJson(response.first)));
      } else {
        await supabase
            .from('goals')
            .update({'title': title, 'target_value': targetValue})
            .eq('id', id);

        if (!mounted) return;
        setState(() {
          final oldGoal = _goals[index!];
          _goals[index] = Goal(
            id: id,
            title: title,
            targetValue: targetValue,
            isCompleted: oldGoal.isCompleted,
          );
        });
      }
    } catch (e) {
      debugPrint("Error saving goal: $e");
    }
  }

  Future<void> _toggleGoal(int id, bool val, int index) async {
    try {
      await supabase.from('goals').update({'is_completed': val}).eq('id', id);
      if (!mounted) return;
      setState(() {
        final current = _goals[index];
        _goals[index] = Goal(
          id: id,
          title: current.title,
          targetValue: current.targetValue,
          isCompleted: val,
        );
      });
    } catch (e) {
      debugPrint("Error toggling goal: $e");
    }
  }

  void _showGoalDialog({Goal? goal, int? index}) {
    final titleController = TextEditingController(text: goal?.title ?? "");
    final targetController = TextEditingController(
      text: goal?.targetValue ?? "",
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(goal == null ? "Add New Goal" : "Edit Goal"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: "Goal Title"),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: targetController,
              // Keyboard set to default text entry
              decoration: const InputDecoration(
                labelText: "Target (e.g. 5km, 3 Liters)",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              if (titleController.text.isNotEmpty) {
                _saveGoal(
                  id: goal?.id,
                  title: titleController.text,
                  targetValue: targetController.text,
                  index: index,
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Progress & Goals")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_goals.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      "Tip: Swipe a goal to the left to delete it",
                      style: TextStyle(
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _goals.length,
                    itemBuilder: (context, i) => Dismissible(
                      key: Key(_goals[i].id.toString()),
                      direction: DismissDirection.endToStart,
                      onDismissed: (dir) async {
                        final id = _goals[i].id;
                        await supabase.from('goals').delete().eq('id', id);
                        if (!mounted) return;
                        setState(() => _goals.removeAt(i));
                      },
                      background: Container(
                        color: Colors.red,
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(Icons.delete, color: Colors.white),
                      ),
                      child: ListTile(
                        title: Text(_goals[i].title),
                        subtitle: _goals[i].targetValue.isNotEmpty
                            ? Text("Target: ${_goals[i].targetValue}")
                            : null,
                        leading: Checkbox(
                          value: _goals[i].isCompleted,
                          onChanged: (val) =>
                              _toggleGoal(_goals[i].id, val!, i),
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () =>
                              _showGoalDialog(goal: _goals[i], index: i),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showGoalDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
