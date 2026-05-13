import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;
import '../models/prayer_models.dart';
import '../database.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  late TextEditingController _nameController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Pre-fill with the current user's name
    _nameController = TextEditingController(text: currentUser.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _updateName() async {
    setState(() => _isLoading = true);
    try {
      currentUser.name = _nameController.text.trim();
      // Update Firebase Auth profile
      await auth.FirebaseAuth.instance.currentUser?.updateDisplayName(currentUser.name);
      
      // Note: Ideally, you'd also persist this to your custom database here
      // Persist the name change to Firestore
      await Database.updateUser(currentUser);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Profile name updated!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error updating name: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changePassword() async {
    if (_isLoading) return;

    // Get the email from FirebaseAuth or fallback to our global currentUser id
    final email = auth.FirebaseAuth.instance.currentUser?.email ?? currentUser.id;

    if (email.isEmpty || email == 'guest_user') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User email not found. Please log in again.")),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await auth.FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Password reset link sent to your email!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } on auth.FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? "Failed to send reset email."),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("An error occurred: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Account Settings")),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: "Display Name",
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
              onPressed: _isLoading ? null : _updateName,
              child: _isLoading ? const CircularProgressIndicator() : const Text("Save Changes"),
            ),
            const Divider(height: 48),
            ListTile(
              title: const Text("Change Password"),
              subtitle: const Text("Receive a secure reset link via email"),
              leading: const Icon(Icons.lock_reset),
              trailing: const Icon(Icons.chevron_right),
              onTap: _changePassword,
            ),
          ],
        ),
      ),
    );
  }
}