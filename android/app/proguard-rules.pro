# Keep Dally application entry & MethodChannel platform bridge
-keep class com.grs.dally.MainActivity { *; }
-keepclassmembers class com.grs.dally.** { *; }

# Keep Flutter embedding & generated plugin registrants
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class xyz.luan.audioplayers.** { *; }
-keep class com.github.dart_lang.jni.** { *; }
-keep class com.github.dart_lang.jni_flutter.** { *; }
-dontwarn io.flutter.embedding.**
-dontwarn kotlin.**
-dontwarn com.google.errorprone.annotations.*
-dontwarn javax.annotation.**
