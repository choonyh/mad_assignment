import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _pass = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _email, decoration: const InputDecoration(labelText: "Email")),
            TextField(controller: _pass, obscureText: true, decoration: const InputDecoration(labelText: "Password")),
            ElevatedButton(
                onPressed: () async {
                  await Supabase.instance.client.auth.signInWithPassword(
                      email: _email.text, password: _pass.text
                  );
                },
                child: const Text("Sign In")
            ),
          ],
        ),
      ),
    );
  }
}
