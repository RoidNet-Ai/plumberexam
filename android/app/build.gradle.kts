import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The upload keystore is written by the release workflow from the repo's
// KEYSTORE_* secrets. The file existing is not enough: an empty secret decodes
// to a zero-byte keystore and the build dies at the signing step, so the test
// is a real password and a real alias, and the fallback is the debug key.
val keystoreProperties = Properties()
val keystoreFile = rootProject.file("key.properties")
val hasReleaseKey: Boolean = run {
    if (!keystoreFile.exists()) return@run false
    keystoreProperties.load(FileInputStream(keystoreFile))
    val store = keystoreProperties.getProperty("storePassword", "")
    val alias = keystoreProperties.getProperty("keyAlias", "")
    val keyFile = rootProject.file("app/upload-key.jks")
    store.isNotBlank() && alias.isNotBlank() && keyFile.exists() && keyFile.length() > 0
}

// The AdMob application id comes from the build, never from a committed file:
// an app that ships another app's id serves no ads and earns nothing.
val admobAppId: String = ((project.findProperty("admobAppId") as String?)
    ?: System.getenv("ADMOB_APP_ID_ANDROID"))
    ?.trim()
    ?.takeIf { it.startsWith("ca-app-pub-") }
    // The ads SDK's provider throws at process start on an empty id, so a
    // build with no id does not start at all. Google's test application id is
    // the only well-formed value available before this app has an AdMob
    // record; the Dart side refuses to request an ad unless it has real unit
    // ids, so nothing is served and nothing is earned.
    ?: "ca-app-pub-3940256099942544~3347511713"

// A release build must never be signed with the debug key by accident in CI.
// The proof lane is the one place that signs with it, and it says so out loud
// with -PallowDebugSigning=true; every other CI release without a keystore
// stops here instead of producing an artifact that cannot be uploaded.
val ciBuild = System.getenv("CI") == "true" || System.getenv("GITHUB_ACTIONS") == "true"
val allowDebugSigning = (project.findProperty("allowDebugSigning") as String?) == "true" ||
    System.getenv("ALLOW_DEBUG_SIGNING") == "true"
val wantsRelease = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
if (ciBuild && wantsRelease && !hasReleaseKey && !allowDebugSigning) {
    throw GradleException(
        "This is a CI release build and android/key.properties carries no usable keystore. " +
            "Write KEYSTORE_* secrets into key.properties, or pass -PallowDebugSigning=true " +
            "for the emulator proof lane, which installs on an emulator and uploads nothing."
    )
}

android {
    namespace = "com.roidnet.plumberexam"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.roidnet.plumberexam"
        minSdk = 23
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = rootProject.file("app/upload-key.jks")
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
