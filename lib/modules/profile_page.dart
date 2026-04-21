import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  File? _image;
  bool _selected = false;
  final picker = ImagePicker();

  final supabase = Supabase.instance.client;
  final _nameController = TextEditingController();
  bool _isLoading = true;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    loadProfileImage();
    _fetchProfileData();
  }

  Future<void> loadProfileImage() async {
    // 1. Get the current user from Supabase
    final user = supabase.auth.currentUser;
    if (user == null) return;

    // 2. Get the local directory
    final appDocDir = await getApplicationDocumentsDirectory();

    // 3. Construct the path using the user's unique ID
    final imagePath = '${appDocDir.path}/profile_${user.id}.png';
    final file = File(imagePath);

    // 4. Check if the file exists and update the UI
    if (await file.exists()) {
      if (!mounted) return;
      setState(() {
        _image = file;
      });
    } else {
      // If no specific file exists, reset to null so it shows the default asset
      setState(() {
        _image = null;
      });
    }
  }

  Future getImageFromGallery() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      if (!mounted) return;
      setState(() {
        _image = File(pickedFile.path);
        _selected = true;
      });
    }
  }

  Future<void> savePicture() async {
    final user = supabase.auth.currentUser;
    if (_image != null && _selected && user != null) {
      try {
        final appDocDir = await getApplicationDocumentsDirectory();

        // Save the file with the unique user ID
        final newImagePath = '${appDocDir.path}/profile_${user.id}.png';
        await _image!.copy(newImagePath);

        if (!mounted) return;
        setState(() => _selected = false);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile image saved.')),
        );
      } catch (e) {
        debugPrint('File error: $e');
      }
    }
  }

  Future<void> _fetchProfileData() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      try {
        final data = await supabase
            .from('profiles')
            .select()
            .eq('id', user.id)
            .maybeSingle();

        if (!mounted) return;

        if (data != null) {
          setState(() {
            _nameController.text = data['name'] ?? "New User";
            _isLoading = false;
          });
        } else {
          // If row doesn't exist, stop loading so user can at least see the page
          setState(() {
            _nameController.text = "New User";
            _isLoading = false;
          });
        }
      } catch (e) {
        debugPrint("Fetch error: $e");
        if (mounted) setState(() => _isLoading = false);
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateDisplayName() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      await supabase
          .from('profiles')
          .update({'name': _nameController.text})
          .eq('id', user.id);
    }
  }

  Future<void> _showEditPasswordDialog() async {
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Change Password"),
        content: TextField(
          controller: passwordController,
          obscureText: true,
          decoration: const InputDecoration(labelText: "New Password"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              if (passwordController.text.length < 6) return;
              try {
                await supabase.auth.updateUser(
                  UserAttributes(password: passwordController.text),
                );

                // IMPORTANT: Context check before using Navigator or ScaffoldMessenger
                if (!mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("Password updated successfully!"),
                  ),
                );
              } catch (e) {
                debugPrint("Password update error: $e");
              }
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Account?", style: TextStyle(color: Colors.red)),
        content: const Text("This will permanently remove your profile and all data."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              final user = supabase.auth.currentUser;
              if (user == null) return;
              try {
                // This works if you set up ON DELETE CASCADE in the Supabase SQL Editor
                await supabase.from('profiles').delete().eq('id', user.id);
                await supabase.auth.signOut();

                if (!mounted) return;
                Navigator.pop(ctx);
              } catch (e) {
                debugPrint("Delete error: $e");
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _image == null
                        ? Image.asset(
                            'assets/profile.png',
                            width: 140,
                            height: 140,
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(70),
                            child: Image.file(
                              _image!,
                              width: 140,
                              height: 140,
                              fit: BoxFit.cover,
                            ),
                          ),
                    const SizedBox(height: 16),
                    if (_isEditing) ...[
                      TextButton.icon(
                        onPressed: getImageFromGallery,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text("Change Photo"),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: 250,
                        child: TextField(
                          controller: _nameController,
                          textAlign: TextAlign.center,
                          decoration: const InputDecoration(
                            labelText: "Display Name",
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () async {
                          await savePicture();
                          await _updateDisplayName();
                          if (mounted) setState(() => _isEditing = false);
                        },
                        child: const Text("Save Changes"),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _isEditing = false),
                        child: const Text(
                          "Cancel",
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ] else ...[
                      Text(
                        _nameController.text,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            supabase.auth.currentUser?.email ?? "",
                            style: TextStyle(
                              color: Colors.black.withValues(alpha: 0.6),
                              fontSize: 16,
                            ),
                          ),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: const Icon(
                              Icons.edit,
                              size: 18,
                              color: Colors.blue,
                            ),
                            onPressed: () => setState(() => _isEditing = true),
                          ),
                        ],
                      ),
                    ],
                    const Divider(height: 50, indent: 30, endIndent: 30),
                    ListTile(
                      leading: const Icon(
                        Icons.lock_outline,
                        color: Colors.blue,
                      ),
                      title: const Text("Change Password"),
                      onTap: _showEditPasswordDialog,
                    ),
                    ListTile(
                      leading: const Icon(Icons.logout, color: Colors.orange),
                      title: const Text("Sign Out"),
                      onTap: () => supabase.auth.signOut(),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.delete_forever,
                        color: Colors.red,
                      ),
                      title: const Text(
                        "Delete Account",
                        style: TextStyle(color: Colors.red),
                      ),
                      onTap: _confirmDeleteAccount,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
