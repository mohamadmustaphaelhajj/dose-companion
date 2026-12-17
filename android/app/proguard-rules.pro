# ML Kit text recognition: the Flutter plugin references the optional
# Chinese, Devanagari, Japanese and Korean recognizers. We only ship the Latin
# one (English, Turkish, French labels), so let R8 drop those references.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Keep ML Kit and its internal vision classes whole in release builds. Text
# reading found nothing on a real phone (2026-12-17); ML Kit finds parts of
# itself by reflection, so R8 must not strip or rename them.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_** { *; }
-keep class com.google.android.gms.vision.** { *; }
