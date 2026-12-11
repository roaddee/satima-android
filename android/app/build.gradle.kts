import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "id.satima.satima"
    // flutter_local_notifications & androidx.core 1.19 mensyaratkan compileSdk 37 (targetSdk tetap bawaan Flutter).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications memerlukan desugaring pustaka Java.
        isCoreLibraryDesugaringEnabled = true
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

        // Firebase (notifikasi push): nilai dibaca dari android/app/google-services.json bila ada, setara plugin
        // google-services tanpa bergantung pada versinya. Tanpa berkas itu aplikasi tetap jalan tanpa push.
        val berkasFirebase = file("google-services.json")
        if (berkasFirebase.exists()) {
            @Suppress("UNCHECKED_CAST")
            val json = groovy.json.JsonSlurper().parse(berkasFirebase) as Map<String, Any?>
            @Suppress("UNCHECKED_CAST")
            val proyek = json["project_info"] as Map<String, Any?>
            @Suppress("UNCHECKED_CAST")
            val klien = (json["client"] as List<Map<String, Any?>>).firstOrNull {
                val info = it["client_info"] as Map<String, Any?>
                (info["android_client_info"] as Map<String, Any?>)["package_name"] == "id.satima.satima"
            } ?: throw GradleException("google-services.json tidak memuat aplikasi Android id.satima.satima")
            @Suppress("UNCHECKED_CAST")
            val idAplikasi = (klien["client_info"] as Map<String, Any?>)["mobilesdk_app_id"] as String
            @Suppress("UNCHECKED_CAST")
            val kunciApi = (klien["api_key"] as List<Map<String, Any?>>).first()["current_key"] as String
            resValue("string", "google_app_id", idAplikasi)
            resValue("string", "gcm_defaultSenderId", proyek["project_number"].toString())
            resValue("string", "google_api_key", kunciApi)
            resValue("string", "google_crash_reporting_api_key", kunciApi)
            resValue("string", "project_id", proyek["project_id"].toString())
            proyek["storage_bucket"]?.let { resValue("string", "google_storage_bucket", it.toString()) }
        }
    }

    buildFeatures {
        resValues = true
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
