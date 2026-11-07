import java.util.Properties
import java.io.File

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseRequested = gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }
val signingFile = System.getenv("USTOZ_SIGNING_PROPERTIES")?.let { File(it) } ?: rootProject.file("key.properties")
val signingData = Properties().apply { if (signingFile.exists()) signingFile.inputStream().use { load(it) } }
val signingReady = listOf("storeFile", "storePassword", "keyAlias", "keyPassword").all { !signingData.getProperty(it).isNullOrBlank() }
val configuredStoreFile = signingData.getProperty("storeFile")?.let { path ->
    val raw = File(path)
    if (raw.isAbsolute) raw else File(signingFile.parentFile, "app/$path")
}
val productionId = System.getenv("USTOZ_APPLICATION_ID")
if (releaseRequested && (!signingReady || productionId.isNullOrBlank() || productionId.startsWith("com.example."))) {
    throw GradleException("Release uchun android/key.properties va USTOZ_APPLICATION_ID sozlanishi kerak. Debug kalit bilan release yig‘ilmaydi.")
}
if (releaseRequested && (configuredStoreFile?.exists() != true || configuredStoreFile?.name == "debug.keystore")) {
    throw GradleException("Release uchun alohida mavjud signing kaliti kerak.")
}

android {
    namespace = "com.example.ustoz_jurnalist"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = if (releaseRequested) productionId!! else "com.example.ustoz_jurnalist"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (signingReady) {
            create("production") {
                storeFile = configuredStoreFile
                storePassword = signingData.getProperty("storePassword")
                keyAlias = signingData.getProperty("keyAlias")
                keyPassword = signingData.getProperty("keyPassword")
            }
        }
    }
    buildTypes {
        release {
            // A production key must be supplied locally; no credentials are committed.
            if (signingReady) signingConfig = signingConfigs.getByName("production")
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
