import 'package:flutter/material.dart';
import 'package:pedometer/pedometer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/daily_log.dart';

class LoggerPage extends StatefulWidget {
  const LoggerPage({super.key});
  @override
  State<LoggerPage> createState() => _LoggerPageState();
}

class _LoggerPageState extends State<LoggerPage> {
  final supabase = Supabase.instance.client;
  String _currentSteps = '0';
  final _calController = TextEditingController();
  List<DailyLog> _logs = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchLogs();
    _initPedometer();
  }

  void _initPedometer() {
    Pedometer.stepCountStream.listen((StepCount event) {
      if (mounted) setState(() => _currentSteps = event.steps.toString());
    }, onError: (error) => debugPrint("Pedometer Error: $error"));
  }

  Future<void> _fetchLogs() async {
    setState(() => _isLoading = true);
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final data = await supabase
          .from('daily_logs')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);

      if (!mounted) return;
      setState(() {
        _logs = data.map((json) => DailyLog.fromJson(json)).toList();
      });
    } catch (e) {
      debugPrint("Fetch error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- NEW: SAVE LOGIC ---
  Future<void> _saveEntry() async {
    if (_calController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please enter calories")));
      return;
    }

    final user = supabase.auth.currentUser;
    if (user == null) return;

    try {
      final response = await supabase.from('daily_logs').insert({
        'user_id': user.id,
        'steps': int.tryParse(_currentSteps) ?? 0,
        'calories': int.tryParse(_calController.text) ?? 0,
      }).select();

      if (!mounted) return;

      setState(() {
        // Add the new log to the top of the list
        _logs.insert(0, DailyLog.fromJson(response.first));
        _calController.clear();
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Entry saved!")));
    } catch (e) {
      debugPrint("Save error: $e");
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error saving: $e")));
      }
    }
  }

  Future<void> _deleteLog(int id, int index) async {
    try {
      await supabase.from('daily_logs').delete().eq('id', id);
      if (!mounted) return;
      setState(() => _logs.removeAt(index));
    } catch (e) {
      debugPrint("Delete error: $e");
      _fetchLogs();
    }
  }

  void _showEditDialog(DailyLog log, int index) {
    final editCalController = TextEditingController(
      text: log.calories.toString(),
    );
    final editStepsController = TextEditingController(
      text: log.steps.toString(),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit Log"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: editStepsController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Steps"),
            ),
            TextField(
              controller: editCalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Calories"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              final newCals =
                  int.tryParse(editCalController.text) ?? log.calories;
              final newSteps =
                  int.tryParse(editStepsController.text) ?? log.steps;

              await supabase
                  .from('daily_logs')
                  .update({'calories': newCals, 'steps': newSteps})
                  .eq('id', log.id);

              if (!mounted) return;

              setState(() {
                _logs[index] = DailyLog(
                  id: log.id,
                  steps: newSteps,
                  calories: newCals,
                  createdAt: log.createdAt,
                );
              });

              Navigator.pop(ctx); // Use dialog context
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Daily Activity")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              child: ListTile(
                leading: const Icon(
                  Icons.directions_walk,
                  size: 40,
                  color: Colors.blue,
                ),
                title: Text(
                  _currentSteps,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text("Current Steps Today"),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _calController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Enter Calories",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),

            // FIXED: Added the function call here
            ElevatedButton(
              onPressed: _saveEntry,
              child: const Text("Save Entry"),
            ),

            const Divider(height: 40),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.swap_horiz, size: 16, color: Colors.grey),
                SizedBox(width: 5),
                Text(
                  "Swipe left to delete entry",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 10),

            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      itemCount: _logs.length,
                      itemBuilder: (context, i) {
                        final log = _logs[i];
                        return Dismissible(
                          key: Key(log.id.toString()),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            color: Colors.red,
                            child: const Icon(
                              Icons.delete,
                              color: Colors.white,
                            ),
                          ),
                          onDismissed: (direction) => _deleteLog(log.id, i),
                          child: Card(
                            child: ListTile(
                              title: Text("${log.steps} Steps"),
                              subtitle: Text("${log.calories} Calories"),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.blue,
                                ),
                                onPressed: () => _showEditDialog(log, i),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
