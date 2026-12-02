import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/constants/app_colors.dart';
import '../../services/cloudinary_service.dart';
import '../../services/group_service.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final GroupService _groupService = GroupService();
  File? _groupImage;
  bool _isUploading = false;
  List<String> _selectedMembers = [];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      setState(() => _groupImage = File(pickedFile.path));
    }
  }

  void _createGroup() async {
    if (_nameController.text.isEmpty || _selectedMembers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a group name and select members"),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isUploading = true);
    String groupPic = 'https://i.pravatar.cc/150?u=group';

    try {
      if (_groupImage != null) {
        final url = await CloudinaryService.uploadImage(_groupImage!);
        if (url != null) groupPic = url;
      }

      await _groupService.createGroup(
        _nameController.text.trim(),
        _descriptionController.text.trim(),
        groupPic,
        _selectedMembers,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Create New Group",
          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _pickImage,
                        child: Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.primaryPurple.withOpacity(0.2), width: 2),
                              ),
                              child: CircleAvatar(
                                radius: 35,
                                backgroundColor: AppColors.bgColor,
                                backgroundImage: _groupImage != null ? FileImage(_groupImage!) : null,
                                child: _groupImage == null ? const Icon(Icons.camera_alt_rounded, color: AppColors.primaryPurple) : null,
                              ),
                            ),
                            if (_groupImage != null)
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: CircleAvatar(
                                  radius: 12,
                                  backgroundColor: AppColors.primaryPurple,
                                  child: const Icon(Icons.edit, color: Colors.white, size: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: TextField(
                          controller: _nameController,
                          style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
                          decoration: InputDecoration(
                            labelText: "Group Name",
                            labelStyle: const TextStyle(color: AppColors.textSecondary),
                            floatingLabelStyle: const TextStyle(color: AppColors.primaryPurple),
                            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300)),
                            focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primaryPurple, width: 2)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _descriptionController,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: InputDecoration(
                      labelText: "Group Description (Optional)",
                      labelStyle: const TextStyle(color: AppColors.textSecondary),
                      floatingLabelStyle: const TextStyle(color: AppColors.primaryPurple),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300)),
                      focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: AppColors.primaryPurple, width: 2)),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFF5F5F5)),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 20, 24, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Select Members",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.textPrimary),
                ),
              ),
            ),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData) return const SizedBox.shrink();
                
                final users = snapshot.data!.docs.where((doc) => doc.id != FirebaseAuth.instance.currentUser?.uid).toList();

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final userData = users[index].data() as Map<String, dynamic>;
                    final userId = users[index].id;
                    final isSelected = _selectedMembers.contains(userId);

                    return CheckboxListTile(
                      value: isSelected,
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            _selectedMembers.add(userId);
                          } else {
                            _selectedMembers.remove(userId);
                          }
                        });
                      },
                      title: Text(
                        userData['name'] ?? 'User',
                        style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w500),
                      ),
                      secondary: CircleAvatar(
                        radius: 22,
                        backgroundImage: NetworkImage(userData['profilePic'] ?? 'https://i.pravatar.cc/150'),
                      ),
                      activeColor: AppColors.primaryPurple,
                      checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 100), // Space for FAB
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isUploading ? null : _createGroup,
        backgroundColor: AppColors.primaryPurple,
        elevation: 4,
        label: _isUploading
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
          : const Text("Create Group", style: TextStyle(fontWeight: FontWeight.bold)),
        icon: _isUploading ? null : const Icon(Icons.check_rounded),
      ),
    );
  }
}
