import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/verse_service.dart';

class OverlayScreen extends StatefulWidget {
  const OverlayScreen({super.key});

  @override
  State<OverlayScreen> createState() => _OverlayScreenState();
}

class _OverlayScreenState extends State<OverlayScreen> {
  Map<String, String> currentVerse = {"text": "Cargando promesa...", "ref": ""};

  @override
  void initState() {
    super.initState();
    _loadVerse();
  }

  Future<void> _loadVerse() async {
    final verse = await VerseService.getCurrentVerse();
    if (mounted) {
      setState(() {
        currentVerse = verse;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A).withOpacity(0.98),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFCD34D), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 20,
                spreadRadius: 2,
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Image.asset('assets/app_logo.png', height: 32, width: 32),
                  IconButton(
                    onPressed: () => FlutterOverlayWindow.closeOverlay(),
                    icon: const Icon(Icons.close, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Verse
              Text(
                "\"${currentVerse['text']}\"",
                textAlign: TextAlign.center,
                style: GoogleFonts.playfairDisplay(
                  fontSize: 20,
                  color: Colors.white,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "— ${currentVerse['ref']}",
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: const Color(0xFFFCD34D),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),

              // Action
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    FlutterOverlayWindow.closeOverlay();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFCD34D),
                    foregroundColor: Colors.black,
                  ),
                  child: const Text("AMÉN"),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}
