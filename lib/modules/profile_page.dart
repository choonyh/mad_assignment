import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    final passController = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text("Profile Settings")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: passController, decoration: const InputDecoration(labelText: "New Password")),
            ElevatedButton(
                onPressed: () async {
                  await supabase.auth.updateUser(UserAttributes(password: passController.text));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Password Updated")));
                },
                child: const Text("Update Password")
            ),
            const Spacer(),
            TextButton(
              onPressed: () async {
                await supabase.functions.invoke('delete-user');
                await supabase.auth.signOut();
              },
              child: const Text("Delete Account", style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }
}
