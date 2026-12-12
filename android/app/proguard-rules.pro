# This app uses the Latin ML Kit recognizer; other scripts are optional.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# ML Kit creates its registrars by name. R8 full mode keeps the class but drops
# the constructor, so reading a receipt silently returns nothing in release.
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
