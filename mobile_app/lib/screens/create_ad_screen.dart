import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';
import '../services/api_config.dart';
import '../services/auth_service.dart';

class CreateAdScreen extends StatefulWidget {
  const CreateAdScreen({super.key});

  @override
  State<CreateAdScreen> createState() => _CreateAdScreenState();
}

class _CreateAdScreenState extends State<CreateAdScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  XFile? _flyerFile;
  XFile? _videoFile;
  Uint8List? _flyerBytes; // For web preview
  String _adMode = 'flyer'; // 'flyer' (Flyer+URL) or 'video' (Video only)
  final _urlController = TextEditingController();
  bool _isLoading = false;
  final AuthService _auth = AuthService();

  Future<void> _pickFlyer() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      maxHeight: 800,
    );
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _flyerFile = image;
        _flyerBytes = bytes;
      });
    }
  }

  Future<void> _pickVideo() async {
    final XFile? video = await _picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 1),
    );
    if (video != null) {
      setState(() => _videoFile = video);
    }
  }

  Future<void> _processPaymentAndSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate based on mode
    if (_adMode == 'flyer') {
      if (_flyerFile == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Debes subir un flyer")));
        return;
      }
      if (_urlController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Ingresa la URL de tu sitio web")));
        return;
      }
    } else {
      // Video mode
      if (_videoFile == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Debes subir un video")));
        return;
      }
    }

    setState(() => _isLoading = true);

    try {
      final user = await _auth.getUserSession();
      if (user == null) throw Exception("No autorizado");

      // Multipart Request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/api/user-ads'),
      );

      request.fields['user_id'] = user['id'].toString();
      request.fields['media_type'] = _adMode == 'flyer' ? 'url' : 'video';
      request.fields['media_url'] =
          _adMode == 'flyer' ? _urlController.text : '';
      request.fields['is_mock_payment'] = 'true';

      // Add flyer using bytes (works on web and mobile)
      if (_flyerFile != null) {
        final bytes = await _flyerFile!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'flyer',
          bytes,
          filename: _flyerFile!.name,
        ));
      }

      // Add video if in video mode
      if (_adMode == 'video' && _videoFile != null) {
        final bytes = await _videoFile!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'video',
          bytes,
          filename: _videoFile!.name,
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("¡Pago exitoso! Anuncio enviado a revisión."),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        throw Exception("Error del servidor: ${response.statusCode}");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: Text("Crear Anuncio", style: GoogleFonts.playfairDisplay()),
        backgroundColor: const Color(0xFF1E293B),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Mode Selector
              Text(
                "Tipo de Anuncio",
                style: GoogleFonts.playfairDisplay(
                  color: const Color(0xFFFCD34D),
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildModeButton(
                      'Flyer + Sitio Web',
                      'flyer',
                      Icons.web,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildModeButton(
                      'Solo Video',
                      'video',
                      Icons.videocam,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // FLYER MODE
              if (_adMode == 'flyer') ...[
                Text(
                  "Paso 1: Sube tu Flyer",
                  style: GoogleFonts.playfairDisplay(
                    color: const Color(0xFFFCD34D),
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Medidas recomendadas: 600x800px. Máximo 2MB.",
                  style: GoogleFonts.inter(color: Colors.grey),
                ),
                const SizedBox(height: 16),

                // Flyer Picker with proper preview
                GestureDetector(
                  onTap: _pickFlyer,
                  child: Container(
                    height: 300,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _flyerBytes != null
                            ? const Color(0xFFFCD34D)
                            : Colors.grey,
                      ),
                    ),
                    child: _flyerBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.memory(
                              _flyerBytes!,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_photo_alternate,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  "Tocar para subir",
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 32),
                Text(
                  "Paso 2: URL de tu sitio web",
                  style: GoogleFonts.playfairDisplay(
                    color: const Color(0xFFFCD34D),
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _urlController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "URL completa (https://...)",
                    labelStyle: const TextStyle(color: Colors.grey),
                    prefixIcon: const Icon(
                      Icons.link,
                      color: Color(0xFFFCD34D),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.grey),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFFCD34D)),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                  ),
                  validator: (v) =>
                      _adMode == 'flyer' && (v == null || v.isEmpty)
                          ? "Requerido"
                          : null,
                ),
              ]

              // VIDEO MODE
              else ...[
                Text(
                  "Sube tu Video Clip",
                  style: GoogleFonts.playfairDisplay(
                    color: const Color(0xFFFCD34D),
                    fontSize: 20,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "Máximo 1 minuto. Formato MP4.",
                  style: GoogleFonts.inter(color: Colors.grey),
                ),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: _pickVideo,
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _videoFile != null
                            ? const Color(0xFFFCD34D)
                            : Colors.grey,
                      ),
                    ),
                    child: _videoFile != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF22C55E),
                                  size: 48,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "Video seleccionado",
                                  style: GoogleFonts.inter(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                FutureBuilder<int>(
                                  future: _videoFile!.length(),
                                  builder: (context, snapshot) {
                                    if (snapshot.hasData) {
                                      return Text(
                                        "${(snapshot.data! / 1024 / 1024).toStringAsFixed(1)} MB",
                                        style: const TextStyle(
                                          color: Colors.grey,
                                        ),
                                      );
                                    }
                                    return const SizedBox.shrink();
                                  },
                                ),
                              ],
                            ),
                          )
                        : const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.videocam,
                                  size: 48,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 8),
                                Text(
                                  "Tocar para subir",
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ],

              const SizedBox(height: 32),
              const Divider(color: Colors.grey),
              const SizedBox(height: 16),

              // Summary and Pay
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Exposición:",
                    style: GoogleFonts.inter(color: Colors.grey),
                  ),
                  Text(
                    "5 Días",
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Costo:", style: GoogleFonts.inter(color: Colors.grey)),
                  Text(
                    "\$2.00",
                    style: GoogleFonts.inter(
                      color: const Color(0xFF22C55E),
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _processPaymentAndSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFCD34D),
                    disabledBackgroundColor: Colors.grey,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.black)
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.credit_card, color: Colors.black),
                            const SizedBox(width: 8),
                            Text(
                              "PAGAR Y PUBLICAR",
                              style: GoogleFonts.inter(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 12),
              const Center(
                child: Text(
                  "Paguelo Facil (Modo Prueba)",
                  style: TextStyle(color: Colors.grey, fontSize: 10),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeButton(String label, String value, IconData icon) {
    final isSelected = _adMode == value;
    return GestureDetector(
      onTap: () => setState(() => _adMode = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFCD34D) : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFFCD34D).withOpacity(isSelected ? 1 : 0.3),
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.black : Colors.grey,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.black : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
