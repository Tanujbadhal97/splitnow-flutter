# Keep SplitNow native bridge
-keep class run.cloud.splitnow.** { *; }

# Keep Google Play Services Code Scanner / ML Kit (fixes googlesamples/mlkit#1018)
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.vision.** { *; }
-keep class com.google.android.gms.internal.mlkit_code_scanner.** { *; }
-keep class com.google.android.gms.common.** { *; }
-keep class com.google.android.gms.tasks.** { *; }
-keep class com.google.firebase.components.** { *; }
-keepclassmembers class * implements com.google.firebase.components.ComponentRegistrar {
    <init>();
}
-dontwarn com.google.mlkit.**
-dontwarn com.google.android.gms.**
