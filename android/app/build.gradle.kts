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
}

flutter {
    source = "../.."
}
