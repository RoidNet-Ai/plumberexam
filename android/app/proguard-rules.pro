# Flutter and the plugins reach their platform classes by reflection.
-keep class io.flutter.** { *; }
-keep class com.google.android.gms.ads.** { *; }
-keep class com.revenuecat.** { *; }
-dontwarn io.flutter.embedding.**

# The ads SDK pulls WorkManager, and WorkManager's room database is built by
# reflection inside androidx.startup. Without this the release build dies in
# InitializationProvider before any Dart code runs, which no test can see.
-keep class androidx.work.impl.WorkDatabase_Impl { <init>(); }
-keep class androidx.work.impl.** { *; }
-keep class androidx.room.** { *; }
