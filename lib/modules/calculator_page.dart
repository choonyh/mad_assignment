import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final _w = TextEditingController();
  final _h = TextEditingController();
  final supabase = Supabase.instance.client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("BMI Tracker")),
      body: Column(
        children: [
          TextField(controller: _w, decoration: const InputDecoration(labelText: "Weight (kg)")),
          TextField(controller: _h, decoration: const InputDecoration(labelText: "Height (cm)")),
          ElevatedButton(
              onPressed: () async {
                double bmi = double.parse(_w.text) / ((double.parse(_h.text)/100) * (double.parse(_h.text)/100));
                await supabase.from('bmi_history').insert({
                  'user_id': supabase.auth.currentUser!.id,
                  'weight': double.parse(_w.text),
                  'height': double.parse(_h.text),
                  'bmi': bmi,
                });
              },
              child: const Text("Save Entry")
          ),
          Expanded(
            child: StreamBuilder(
              stream: supabase.from('bmi_history').stream(primaryKey: ['id']),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const CircularProgressIndicator();
                final logs = snapshot.data!;
                return ListView.builder(
                  itemCount: logs.length,
                  itemBuilder: (context, i) => ListTile(
                    title: Text("BMI: ${logs[i]['bmi']}"),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(icon: const Icon(Icons.edit), onPressed: () {
                          // Add update logic here
                        }),
                        IconButton(icon: const Icon(Icons.delete), onPressed: () async {
                          await supabase.from('bmi_history').delete().eq('id', logs[i]['id']);
                        }),
                      ],
                    ),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }
}
