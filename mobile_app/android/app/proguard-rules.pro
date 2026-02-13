# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# WebView Flutter
-keep class io.flutter.plugins.webviewflutter.** { *; }
-keep class android.webkit.** { *; }

# Unity Ads
-keep class com.unity3d.services.** { *; }
-keep class com.unity3d.ads.** { *; }

# Google Mobile Ads (If any transitive dependency remains, just in case)
-keep class com.google.android.gms.ads.** { *; }

# O3D / Model Viewer
# Ensure JS interfaces are kept if they use @JavascriptInterface
-keepattributes JavascriptInterface
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
