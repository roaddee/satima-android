import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "id.satima.satima"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "id.satima.satima"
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

    // Kunci rilis: dari android/key.properties (lokal) atau variabel lingkungan (GitHub Actions).
    // Tanpa kunci, APK rilis ditandatangani kunci debug (hanya untuk uji).
    val kunci = Properties().apply {
        val berkas = rootProject.file("key.properties")
        if (berkas.exists()) berkas.inputStream().use { load(it) }
    }
    fun nilai(prop: String, env: String): String? = kunci.getProperty(prop) ?: System.getenv(env)?.takeIf { it.isNotBlank() }
    val berkasKunci = nilai("storeFile", "SATIMA_KEYSTORE")

    signingConfigs {
        if (berkasKunci != null) {
            create("rilis") {
                storeFile = file(berkasKunci)
                storePassword = nilai("storePassword", "SATIMA_KEYSTORE_PASSWORD")
                keyAlias = nilai("keyAlias", "SATIMA_KEY_ALIAS")
                keyPassword = nilai("keyPassword", "SATIMA_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (berkasKunci != null) signingConfigs.getByName("rilis") else signingConfigs.getByName("debug")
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
