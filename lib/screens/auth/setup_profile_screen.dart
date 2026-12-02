import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/user_service.dart';
import '../../core/constants/app_colors.dart';
import '../home/home_screen.dart';

class SetupProfileScreen extends StatefulWidget {
  const SetupProfileScreen({super.key});

  @override
  State<SetupProfileScreen> createState() => _SetupProfileScreenState();
}

class _SetupProfileScreenState extends State<SetupProfileScreen> {
  final PageController _pageController = PageController();
  final _formKey = GlobalKey<FormState>();
  
  final _nameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _ageController = TextEditingController();
  
  DateTime? _selectedDate;
  int _currentPage = 0;
  bool _isLoading = false;
  final UserService _userService = UserService();

  @override
  void initState() {
    super.initState();
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user != null) {
      _nameController.text = user.displayName ?? "";
    }
  }

  void _nextPage() async {
    // Validate current field before moving
    bool isValid = false;
    if (_currentPage == 0) isValid = _nameController.text.isNotEmpty;
    if (_currentPage == 1) {
      if (_usernameController.text.length < 3) {
        _showError("Username too short");
        return;
      }
      setState(() => _isLoading = true);
      final unique = await _userService.isUsernameUnique(_usernameController.text.trim());
      setState(() => _isLoading = false);
      if (!unique) {
        _showError("Username already taken");
        return;
      }
      isValid = true;
    }
    if (_currentPage == 2) isValid = _selectedDate != null;
    if (_currentPage == 3) isValid = _cityController.text.isNotEmpty && _stateController.text.isNotEmpty;

    if (isValid) {
      if (_currentPage < 3) {
        _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
      } else {
        _submit();
      }
    } else {
      _showError("Please fill the field to continue");
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.redAccent));
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        final age = DateTime.now().year - picked.year;
        _ageController.text = age.toString();
      });
    }
  }

  void _submit() async {
    setState(() => _isLoading = true);
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final userData = {
        'id': auth.user!.uid,
        'name': _nameController.text.trim(),
        'username': _usernameController.text.trim().toLowerCase(),
        'email': auth.user!.email,
        'city': _cityController.text.trim(),
        'state': _stateController.text.trim(),
        'age': int.parse(_ageController.text),
        'dob': _selectedDate!.millisecondsSinceEpoch,
        'profilePic': auth.user!.photoURL ?? 'https://i.pravatar.cc/150?u=${auth.user!.uid}',
        'isProfileComplete': true,
      };

      await _userService.createUserFromMap(auth.user!.uid, userData);
      await auth.refreshUserData();

      if (mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _currentPage > 0 ? IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut),
        ) : null,
        title: LinearProgressIndicator(
          value: (_currentPage + 1) / 4,
          backgroundColor: AppColors.primaryPurple.withOpacity(0.1),
          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryPurple),
        ),
      ),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (v) => setState(() => _currentPage = v),
        children: [
          _buildQuestionPage("What's your full name?", "Enter your name", _nameController, Icons.person_outline),
          _buildQuestionPage("Pick a unique username", "Username", _usernameController, Icons.alternate_email),
          _buildDobPage(),
          _buildLocationPage(),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _nextPage,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryPurple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: _isLoading 
              ? const CircularProgressIndicator(color: Colors.white)
              : Text(_currentPage == 3 ? "Finish" : "Next", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionPage(String title, String hint, TextEditingController controller, IconData icon) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(height: 32),
          TextField(
            controller: controller,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: Icon(icon, color: AppColors.primaryPurple),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDobPage() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("When were you born?", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(height: 32),
          GestureDetector(
            onTap: () => _selectDate(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, color: AppColors.primaryPurple),
                  const SizedBox(width: 16),
                  Text(
                    _selectedDate == null ? "Select Date of Birth" : "${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}",
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationPage() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Where are you located?", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(height: 32),
          TextField(
            controller: _cityController,
            decoration: InputDecoration(
              hintText: "City",
              prefixIcon: const Icon(Icons.location_city, color: AppColors.primaryPurple),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _stateController,
            decoration: InputDecoration(
              hintText: "State",
              prefixIcon: const Icon(Icons.map_outlined, color: AppColors.primaryPurple),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ],
      ),
    );
  }
}
