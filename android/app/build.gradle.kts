import com.android.build.api.artifact.SingleArtifact
import java.util.Properties
import java.util.zip.ZipFile

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Signing (docs/release.md, ADR 0012, 0033). The permanent release key never
// gets here: release.yml signs the finished APK in a job of its own.
// android/key.properties (git-ignored) is for local release builds with a key
// of your own. Without it, release builds use the debug key.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val ownStoreFile: String? = keystoreProperties.getProperty("storeFile")

// Plugins bring their libraries for every processor, also for those Flutter
// builds no code for. Android then takes the app for one of that processor and
// cannot start it (docs/adr/0010).
val abiOf = mapOf(
    "android-arm" to "armeabi-v7a",
    "android-arm64" to "arm64-v8a",
    "android-x64" to "x86_64",
    "android-x86" to "x86",
)
val builtAbis: Set<String> =
    (findProperty("target-platform") as String?)?.split(",")?.mapNotNull { abiOf[it.trim()] }?.toSet().orEmpty()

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
        if (builtAbis.isNotEmpty()) {
            jniLibs.excludes += (abiOf.values - builtAbis).map { "**/$it/*.so" }
        }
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
        if (ownStoreFile != null) {
            create("release") {
                storeFile = rootProject.file(ownStoreFile)
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (ownStoreFile != null) "release" else "debug")
        }
    }

    dependenciesInfo {
        // No Google-encrypted dependency metadata blob (F-Droid friendly).
        includeInApk = false
        includeInBundle = false
    }
}

/** Looks at the finished APK: each processor has everything, and there is no other. */
abstract class CheckApkLibs : DefaultTask() {
    @get:InputDirectory
    abstract val apks: DirectoryProperty

    @get:Input
    abstract val abis: SetProperty<String>

    @TaskAction
    fun check() {
        val files = apks.get().asFile.walk().filter { it.extension == "apk" }.toList()
        check(files.isNotEmpty()) { "There is no APK to check." }
        for (apk in files) {
            val libs = ZipFile(apk).use { zip ->
                zip.entries().asSequence().map { it.name.split("/") }.filter { it.size == 3 && it[0] == "lib" }
                    .groupBy({ it[1] }, { it[2] })
            }
            check(libs.keys == abis.get()) { "${apk.name} is for ${libs.keys}, not for ${abis.get()}." }
            for ((abi, names) in libs) {
                val missing = listOf("libapp.so", "libflutter.so", "libwg-go.so") - names.toSet()
                check(missing.isEmpty()) { "${apk.name} lacks $missing for $abi." }
                val unwanted = names.filter { it == "libwg.so" || it == "libwg-quick.so" }
                check(unwanted.isEmpty()) { "${apk.name} contains $unwanted for $abi." }
            }
            logger.lifecycle("${apk.name}: ${libs.map { "${it.key} (${it.value.size})" }}")
        }
    }
}

androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        if (builtAbis.isEmpty()) return@onVariants
        val checked = tasks.register<CheckApkLibs>("checkReleaseApkLibs") {
            apks.set(variant.artifacts.get(SingleArtifact.APK))
            abis.set(builtAbis)
        }
        tasks.matching { it.name == "assembleRelease" }.configureEach { finalizedBy(checked) }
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
