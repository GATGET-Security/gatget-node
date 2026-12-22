import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signing (docs/release.md, ADR 0012). The release key comes from
// - environment variables, set by tool/release/build_signed_apk.sh from the
//   GitHub secrets (CI and release builds), or
// - android/key.properties for local release builds (git-ignored).
// Without either, release builds use the debug key (local development only);
// GATGET_REQUIRE_RELEASE_KEY=true turns that fallback into an error.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

fun signingSetting(env: String, property: String): String? =
    System.getenv(env)?.takeIf { it.isNotBlank() } ?: keystoreProperties.getProperty(property)

val releaseStoreFile = signingSetting("GATGET_KEYSTORE_FILE", "storeFile")
val hasReleaseKey = releaseStoreFile != null
if (!hasReleaseKey && System.getenv("GATGET_REQUIRE_RELEASE_KEY") == "true") {
    throw GradleException("Release signing is required, but no release key is configured.")
}

android {
    namespace = "dev.gatget.node"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // The tunnel library uses java.time, which Android 7 does not have.
        isCoreLibraryDesugaringEnabled = true
    }

    packaging {
        // Programs for rooted phones, under the GPL. The app does not use
        // them, so it does not ship them (docs/adr/0024).
        jniLibs.excludes += listOf("**/libwg.so", "**/libwg-quick.so")
    }

    defaultConfig {
        applicationId = "dev.gatget.node"
        // local_auth and flutter_secure_storage need API 24+.
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = rootProject.file(releaseStoreFile!!)
                storePassword = signingSetting("GATGET_KEYSTORE_PASSWORD", "storePassword")
                keyAlias = signingSetting("GATGET_KEY_ALIAS", "keyAlias")
                keyPassword = signingSetting("GATGET_KEY_PASSWORD", "keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
        }
    }

    dependenciesInfo {
        // No Google-encrypted dependency metadata blob (F-Droid friendly).
        includeInApk = false
        includeInBundle = false
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Theme.AppCompat for the launch theme (required by local_auth on Android <= 8).
    implementation("androidx.appcompat:appcompat:1.7.0")
    // The official WireGuard tunnel for Android.
    implementation("com.wireguard.android:tunnel:1.0.20260102")
    // Reads QR codes on the device, without Google services.
    implementation("com.journeyapps:zxing-android-embedded:4.3.0")
    implementation("com.google.zxing:core:3.5.3")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
