# ML Kit text recognition: the Flutter plugin references the optional
# Chinese, Devanagari, Japanese and Korean recognizers. We only ship the Latin
# one (English, Turkish, French labels), so let R8 drop those references.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
