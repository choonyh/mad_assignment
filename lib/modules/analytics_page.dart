import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AnalyticsPage extends StatelessWidget {
  const AnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    return Scaffold(
      appBar: AppBar(title: const Text("Progress & Goals")),
      body: StreamBuilder(
        stream: supabase.from('goals').stream(primaryKey: ['id']),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const CircularProgressIndicator();
          final goals = snapshot.data!;
          return ListView.builder(
            itemCount: goals.length,
            itemBuilder: (context, i) => Dismissible(
              key: Key(goals[i]['id'].toString()),
              onDismissed: (dir) async => await supabase.from('goals').delete().eq('id', goals[i]['id']),
              child: CheckboxListTile(
                title: Text(goals[i]['title']),
                value: goals[i]['is_completed'],
                onChanged: (val) async {
                  await supabase.from('goals').update({'is_completed': val}).eq('id', goals[i]['id']);
                },
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await supabase.from('goals').insert({
            'user_id': supabase.auth.currentUser!.id,
            'title': 'New Goal',
            'is_completed': false
          });
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
