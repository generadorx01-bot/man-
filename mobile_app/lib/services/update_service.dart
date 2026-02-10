import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api_config.dart';

class UpdateService {
  static Future<void> checkForUpdates(BuildContext context) async {
    try {
      // 1. Get current app version
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version; // e.g., "1.0.15"
      final currentBuild = int.parse(packageInfo.buildNumber); // e.g., 16

      print("Current Version: $currentVersion+$currentBuild");

      // 2. Fetch latest version from server
      final response = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/updates/version.json'));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final String remoteVersionFull = data['version']; // e.g., "1.0.16+17"
        final String apkUrl = data['url'];
        final String notes = data['notes'] ?? "Nueva actualización disponible.";

        // Parse remote version
        final parts = remoteVersionFull.split('+');
        // final remoteVer = parts[0];
        final remoteBuild = int.parse(parts[1]);

        // 3. Compare build numbers (simplest way)
        if (remoteBuild > currentBuild) {
          print("Update available: $remoteVersionFull");
          if (context.mounted) {
            _showUpdateDialog(context, remoteVersionFull, notes, apkUrl);
          }
        } else {
          print("App is up to date.");
        }
      }
    } catch (e) {
      print("Error checking for updates: $e");
    }
  }

  static void _showUpdateDialog(
      BuildContext context, String version, String notes, String url) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("Nueva Versión Disponible"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Versión $version"),
            const SizedBox(height: 10),
            const Text("Novedades:",
                style: TextStyle(fontWeight: FontWeight.bold)),
            Text(notes),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Más tarde"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _downloadUpdate(url);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFCD34D),
              foregroundColor: Colors.black,
            ),
            child: const Text("Actualizar Ahora"),
          ),
        ],
      ),
    );
  }

  static Future<void> _downloadUpdate(String url) async {
    final uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }
}
