import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:workmanager/workmanager.dart';
import 'verse_service.dart';

@pragma("vm:entry-point")
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    print("Native called background task: $task");
    try {
      if (task == "showOverlay") {
        // Must match registerPeriodicTask taskName or be handled generically
        // Ensure Random Verse is updated if 30 mins passed
        await VerseService.getCurrentVerse();

        if (await FlutterOverlayWindow.isPermissionGranted()) {
          await FlutterOverlayWindow.showOverlay(
            enableDrag: true,
            flag: OverlayFlag.defaultFlag,
            alignment: OverlayAlignment.center,
            visibility: NotificationVisibility.visibilityPublic,
            height: 600,
            width: WindowSize.matchParent,
          );
        } else {
          print("Overlay permission not granted");
        }
      }
    } catch (err) {
      print("Error in background task: $err");
    }
    return Future.value(true);
  });
}
