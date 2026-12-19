# Flutter standard wrapper rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep annotations, signatures, reflection metadata
-keepattributes *Annotation*
-keepattributes Signature
-keepattributes InnerClasses
-keepattributes EnclosingMethod

# Firebase & Crashlytics
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception
-dontwarn com.google.android.gms.**
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-keep class com.google.firebase.** { *; }

# Flutter Local Notifications
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn com.dexterous.flutterlocalnotifications.**

# Printing & PDF libraries
-dontwarn net.nfet.flutter.printing.**
-keep class net.nfet.flutter.printing.** { *; }

# Image Picker & Image Cropper
-dontwarn io.flutter.plugins.imagepicker.**
-keep class io.flutter.plugins.imagepicker.** { *; }
-dontwarn vn.hunghd.flutter.plugins.imagecropper.**
-keep class vn.hunghd.flutter.plugins.imagecropper.** { *; }

# Security & Secure Storage
-dontwarn androidx.security.crypto.**
-keep class androidx.security.crypto.** { *; }
-dontwarn com.it_nomads.fluttersecurestorage.**
-keep class com.it_nomads.fluttersecurestorage.** { *; }
-dontwarn com.google.crypto.tink.**
-keep class com.google.crypto.tink.** { *; }

# App Package & MainActivity
-keep class com.herambh.invoicify.** { *; }

# Share Plus
-dontwarn dev.fluttercommunity.plus.share.**
-keep class dev.fluttercommunity.plus.share.** { *; }

# Play Core deferred components / split install (Flutter embedding optional reference)
-dontwarn com.google.android.play.core.**

