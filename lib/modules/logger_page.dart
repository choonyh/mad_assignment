import 'package:flutter/material.dart';
import 'package:pedometer/pedometer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoggerPage extends StatefulWidget {
  const LoggerPage({super.key});
  @override
  State<LoggerPage> createState() => _LoggerPageState();
}

class _LoggerPageState extends State<LoggerPage> {
  final supabase = Supabase.instance.client;
  String _steps = '0';
  final _calController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Initialize Pedometer Stream
    Pedometer.stepCountStream.listen(
          (StepCount event) => setState(() => _steps = event.steps.toString()),
      onError: (error) => print("Pedometer Error: $error"),
    );
  }

  // CRUD: CREATE
  Future<void> _saveLog() async {
    if (_calController.text.isEmpty) return;
    await supabase.from('daily_logs').insert({
      'user_id': supabase.auth.currentUser!.id,
      'steps': int.parse(_steps),
      'calories': int.parse(_calController.text),
    });
    _calController.clear();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Log Saved!")));
  }

  // CRUD: UPDATE (Adjust Calories)
  Future<void> _updateCalories(int id, int newCal) async {
    await supabase.from('daily_logs').update({'calories': newCal}).eq('id', id);
  }

  // CRUD: DELETE
  Future<void> _deleteLog(int id) async {
    await supabase.from('daily_logs').delete().eq('id', id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Daily Activity")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // STEP DISPLAY
            Card(
              child: ListTile(
                leading: const Icon(Icons.directions_walk, size: 40),
                title: Text(_steps, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                subtitle: const Text("Steps detected by sensor"),
              ),
            ),
            const SizedBox(height: 20),
            // CALORIE INPUT
            TextField(
              controller: _calController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: "Calories Consumed", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: _saveLog, child: const Text("Save Daily Entry")),
            const Divider(height: 40),
            const Text("Recent Logs (Swipe to delete)", style: TextStyle(fontWeight: FontWeight.bold)),

            // CRUD: READ (History List)
            Expanded(
              child: StreamBuilder(
                stream: supabase.from('daily_logs').stream(primaryKey: ['id']).order('id'),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  final logs = snapshot.data!;
                  return ListView.builder(
                    itemCount: logs.length,
                    itemBuilder: (context, i) {
                      return Dismissible(
                        key: Key(logs[i]['id'].toString()),
                        background: Container(color: Colors.red, child: const Icon(Icons.delete, color: Colors.white)),
                        onDismissed: (direction) => _deleteLog(logs[i]['id']), // DELETE CALL
                        child: ListTile(
                          title: Text("${logs[i]['steps']} Steps"),
                          subtitle: Text("${logs[i]['calories']} kcal"),
                          trailing: IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              // Trigger a dialog to update calories
                              _showEditDialog(logs[i]['id'], logs[i]['calories']);
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(int id, int currentCal) {
    final editController = TextEditingController(text: currentCal.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Edit Calories"),
        content: TextField(controller: editController, keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              _updateCalories(id, int.parse(editController.text)); // UPDATE CALL
              Navigator.pop(ctx);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }
}
