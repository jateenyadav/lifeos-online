# Money (SpendSense) native components are referenced from the manifest; keep them.
-keep class com.lifeos.lifeos_mobile.spendsense.** { *; }

# Google ML Kit text recognition (bundled Latin model only).
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Flutter deferred components (unused) reference Play Core.
-dontwarn com.google.android.play.core.**
