import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kReleaseMode, kIsWeb;
import 'package:confetti/confetti.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';
import 'player_screen.dart';

class PremiereCardScreen extends StatefulWidget {
  final String title;
  final String? coverImage;
  final String url;
  final String type; // youtube, spotify, message, etc.

  const PremiereCardScreen({
    super.key,
    required this.title,
    this.coverImage,
    required this.url,
    this.type = 'youtube',
  });

  @override
  State<PremiereCardScreen> createState() => _PremiereCardScreenState();
}

class _PremiereCardScreenState extends State<PremiereCardScreen>
    with SingleTickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;
  bool _showFront = true;

  // Unity Ads Placement ID
  final String _adPlacementId = 'Rewarded_Android';
  bool _isAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 5));
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutBack),
    );

    // Start confetti and flip animation on entry
    Future.delayed(const Duration(milliseconds: 200), () {
      _confettiController.play();
      _flipController.forward();
    });

    _flipAnimation.addListener(() {
      if (_flipAnimation.value >= 0.75 && _showFront) {
        setState(() => _showFront = false);
      }
    });

    if (!kIsWeb) {
      _loadAd();
      // Auto-enable play after 3s if ad fails to load
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && !_isAdLoaded) {
          setState(() => _isAdLoaded = true);
        }
      });
    } else {
      // On web, Ads not available, skip ad
      setState(() => _isAdLoaded = true);
    }
  }

  void _loadAd() {
    UnityAds.load(
      placementId: _adPlacementId,
      onComplete: (placementId) {
        debugPrint('✅ Unity Ad Loaded: $placementId');
        setState(() {
          _isAdLoaded = true;
        });
      },
      onFailed: (placementId, error, message) {
        debugPrint('❌ Unity Ad Failed: $placementId $error $message');
        setState(() => _isAdLoaded = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error Carga Anuncio: $error - $message'),
              backgroundColor: Colors.redAccent,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      },
    );
  }

  void _onPlayPressed() {
    if (!kIsWeb) {
      _showAdThenPlay();
    } else {
      _navigateToContent();
    }
  }

  void _showAdThenPlay() {
    UnityAds.showVideoAd(
      placementId: _adPlacementId,
      onComplete: (placementId) {
        debugPrint('🎁 Video Ad Complete: $placementId');
        _navigateToContent();
      },
      onFailed: (placementId, error, message) {
        debugPrint('❌ Video Ad Failed: $placementId $error $message');
        _navigateToContent();
      },
      onSkipped: (placementId) {
        debugPrint('⏩ Video Ad Skipped: $placementId');
        _navigateToContent();
      },
    );
  }

  void _navigateToContent() {
    if (widget.type == 'youtube' || widget.type == 'message') {
      // Play inside the app
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PlayerScreen(
            videoUrl: widget.url,
            title: widget.title,
          ),
        ),
      );
    } else {
      // Open externally
      final uri = Uri.parse(widget.url);
      launchUrl(uri, mode: LaunchMode.externalApplication);
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor:
          const Color.fromARGB(230, 0, 0, 0), // Black with 90% opacity
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              particleDrag: 0.05,
              emissionFrequency: 0.05,
              numberOfParticles: 30,
              gravity: 0.1,
              shouldLoop: false,
              colors: const [
                Color(0xFFFCD34D),
                Colors.redAccent,
                Colors.blueAccent,
                Colors.greenAccent,
                Colors.purpleAccent,
                Colors.white,
              ],
            ),
          ),

          // Close Button
          Positioned(
            top: 50,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          // Animated Card
          Center(
            child: AnimatedBuilder(
              animation: _flipAnimation,
              builder: (context, child) {
                final angle = _flipAnimation.value * 4 * pi;
                final showBack = _flipAnimation.value >= 0.75;
                final cardAngle = angle % (2 * pi);
                final isFlipped = cardAngle > pi / 2 && cardAngle < 3 * pi / 2;

                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(angle),
                  child: showBack
                      ? (isFlipped
                          ? Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()..rotateY(pi),
                              child: _buildBackCard(),
                            )
                          : _buildBackCard())
                      : (isFlipped
                          ? Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()..rotateY(pi),
                              child: _buildFrontCard(),
                            )
                          : _buildFrontCard()),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFrontCard() {
    return Container(
      width: 300,
      height: 420,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(153, 252, 211, 77),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.star, color: Color(0xFFFCD34D), size: 80),
          const SizedBox(height: 20),
          Text(
            "¡ESTRENO!",
            style: GoogleFonts.playfairDisplay(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 10),
          const Text("Toca para revelar",
              style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildBackCard() {
    return Container(
      width: 300,
      height: 420,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color.fromARGB(153, 252, 211, 77),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full Cover Image
            widget.coverImage != null && widget.coverImage!.isNotEmpty
                ? Image.network(
                    widget.coverImage!,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, st) => Container(
                      color: const Color(0xFF1E293B),
                      child: const Center(
                        child: Icon(Icons.image_not_supported,
                            size: 60, color: Colors.white38),
                      ),
                    ),
                  )
                : Container(
                    color: const Color(0xFF1E293B),
                    child: const Center(
                      child: Icon(Icons.movie, size: 60, color: Colors.white38),
                    ),
                  ),

            // Gradient overlay at bottom
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withAlpha(200),
                      Colors.black.withAlpha(240),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _onPlayPressed,
                      icon: _isAdLoaded
                          ? const Icon(Icons.play_circle_fill, size: 28)
                          : const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.black),
                            ),
                      label: Text(_isAdLoaded ? "REPRODUCIR" : "CARGANDO..."),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFCD34D),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        textStyle: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
