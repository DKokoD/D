import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import '../models/prayer_models.dart';
import '../database.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController nCtrl = TextEditingController();
  final TextEditingController eCtrl = TextEditingController();
  final TextEditingController pCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    nCtrl.dispose();
    eCtrl.dispose();
    pCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRegister(BuildContext context) async {
    if (nCtrl.text.trim().isEmpty ||
        eCtrl.text.trim().isEmpty ||
        pCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all fields")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Create the Auth Account
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: eCtrl.text.trim(),
        password: pCtrl.text.trim(),
      );

      // 2. Create the Firestore Profile
      await Database.insertUser(
        User(
          id: credential.user?.email ?? eCtrl.text.trim(),
          name: nCtrl.text.trim(),
          experience: false,
        ),
      );

      if (context.mounted) {
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Registration failed")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            TextField(
              controller: nCtrl,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: "Full Name"),
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: eCtrl,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: "Email"),
              onSubmitted: (_) => FocusScope.of(context).nextFocus(),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: pCtrl,
              textInputAction: TextInputAction.done,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Password"),
              onSubmitted: (_) => _handleRegister(context),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _isLoading ? null : () => _handleRegister(context),
              child: _isLoading 
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text("Create Account"),
            ),
          ],
        ),
      ),
    );
  }
}
