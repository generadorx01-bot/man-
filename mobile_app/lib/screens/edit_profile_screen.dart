import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _authService = AuthService();
  bool _isLoading = false;
  int? _userId;
  String? _selectedAvatar;

  // Predefined gorgeous avatars (DiceBear Avataaars)
  final List<String> _avatarOptions = [
    // Male-ish
    "https://api.dicebear.com/7.x/avataaars/png?seed=Felix",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Zack",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Glen",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Leo",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Christopher",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Jack",
    // Female-ish
    "https://api.dicebear.com/7.x/avataaars/png?seed=Lia",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Milo",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Sura",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Betty",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Aneka",
    "https://api.dicebear.com/7.x/avataaars/png?seed=Lilly",
  ];

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await _authService.getUserSession();
    if (user != null) {
      setState(() {
        _userId = user['id'];
        _nameController.text = user['name'] ?? '';
        _selectedAvatar = user['avatar'];
      });
    }
  }

  Future<void> _saveProfile() async {
    if (_userId == null) return;
    setState(() => _isLoading = true);

    final name = _nameController.text;
    final avatar = _selectedAvatar ?? "";

    final result = await _authService.updateProfile(_userId!, name, avatar);

    setState(() => _isLoading = false);

    if (result['success']) {
      // Update local session
      final updatedUser = result['data'];
      await _authService.saveUserSession(updatedUser);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Perfil actualizado correctamente")),
        );
        Navigator.pop(context, true); // Return true to refresh parent
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'])),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Editar Perfil", style: GoogleFonts.playfairDisplay()),
        backgroundColor: const Color(0xFF0F172A),
      ),
      body: Container(
        height: double.infinity,
        color: const Color(0xFF1E293B),
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar Preview
              Center(
                child: CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFFFCD34D),
                  backgroundImage: _selectedAvatar != null
                      ? NetworkImage(_selectedAvatar!)
                      : null,
                  child: _selectedAvatar == null
                      ? const Icon(Icons.person, size: 50, color: Colors.black)
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              const Center(
                  child: Text("Elige tu Avatar",
                      style: TextStyle(color: Colors.white70))),
              const SizedBox(height: 16),

              // Avatar Selector Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: _avatarOptions.length,
                itemBuilder: (context, index) {
                  final url = _avatarOptions[index];
                  final isSelected = _selectedAvatar == url;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedAvatar = url;
                      });
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(
                                color: const Color(0xFFFCD34D), width: 3)
                            : null,
                      ),
                      child: CircleAvatar(
                        backgroundColor: Colors.grey[800],
                        backgroundImage: NetworkImage(url),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 24),
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: "Nombre",
                  filled: true,
                  fillColor: Color(0xFF0F172A),
                  labelStyle: TextStyle(color: Colors.grey),
                  prefixIcon: Icon(Icons.person, color: Colors.white70),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFCD34D),
                    foregroundColor: Colors.black,
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator()
                      : const Text("GUARDAR CAMBIOS",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
