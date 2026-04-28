import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pedometer/pedometer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/daily_log.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LoggerPage extends StatefulWidget {
  const LoggerPage({super.key});
  @override
  State<LoggerPage> createState() => _LoggerPageState();
}

class _LoggerPageState extends State<LoggerPage> {
  final supabase = Supabase.instance.client;

  int steps = 0;
  late StreamSubscription<PedestrianStatus> _statusSub;
  late StreamSubscription<StepCount> _stepSub;

  List<DailyLog> _logs = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchLogs();
    _initPermission();
  }

  @override
  void dispose() {
    _stepSub.cancel();
    _statusSub.cancel();
    super.dispose();
  }

  Future<void> _initPermission() async {
    var status = await Permission.activityRecognition.status;

    if (status.isDenied) {
      status = await Permission.activityRecognition.request();
    }

    if (status.isGranted) {
      _initPedometer();
    } else {
      debugPrint("Permission denied");
    }
  }

  Future<void> _initPedometer() async {
    try{
      _stepSub = Pedometer.stepCountStream.listen(
        onStepCount,
        onError: (error) => debugPrint("Fetch Step Error: $error"),
        cancelOnError: true,
      );

      _statusSub = Pedometer.pedestrianStatusStream.listen(
            (status) => debugPrint("Pedestrian Status: ${status.status}"),
        onError: (error) => debugPrint("Status Error: $error"),
        cancelOnError: true,
      );
    }catch(e){
      debugPrint("Pedometer error: $e");
    }
  }

  Future<void> onStepCount(StepCount event) async {
    final prefs = await SharedPreferences.getInstance();
    final DateTime now = DateTime.now();
    final String today = "${now.year}-${now.month}-${now.day}";

    int? _initialSteps = prefs.getInt('_initialSteps');
    String? _lastDate = prefs.getString('last_step_date');

    if(_lastDate != today){
      _initialSteps = event.steps;
      await prefs.setInt('_initialSteps', event.steps);
      await prefs.setString('last_step_date', today);
    }

    if(event.steps < (_initialSteps ?? 0)){
      _initialSteps = 0;
      await prefs.setInt('_initialSteps', 0);
    }

    if(mounted){
      setState(() {
        steps =event.steps - (_initialSteps ?? event.steps);
      });
    }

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
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final now = DateTime.now();

    final date = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    try {
      final response = await supabase.from('daily_logs').insert({
        'user_id': user.id,
        'steps': steps,
        'date' : date,
      }).select();

      if (!mounted) return;

      setState(() {
        // Add the new log to the top of the list
        _logs.insert(0, DailyLog.fromJson(response.first));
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

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit Log"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {

              await supabase
                  .from('daily_logs')
                  .update({})
                  .eq('id', log.id);

              if (!mounted) return;

              setState(() {
                _logs[index] = DailyLog(
                  id: log.id,
                  steps: log.steps,
                  date: log.date,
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
                  steps.toString(),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: const Text("Current Steps Today"),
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
                        subtitle: Text(log.date),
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
