import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

/**
 * Firebase (notifikasi push): nilai dibaca dari google-services.json varian, setara plugin google-services tanpa
 * bergantung pada versinya. Tanpa berkas itu aplikasi tetap jalan tanpa push.
 */
fun pasangFirebase(tujuan: com.android.build.api.dsl.VariantDimension, berkasFirebase: File, paket: String) {
    if (!berkasFirebase.exists()) return
    @Suppress("UNCHECKED_CAST")
    val json = groovy.json.JsonSlurper().parse(berkasFirebase) as Map<String, Any?>
    @Suppress("UNCHECKED_CAST")
    val proyek = json["project_info"] as Map<String, Any?>
    @Suppress("UNCHECKED_CAST")
    val klien = (json["client"] as List<Map<String, Any?>>).firstOrNull {
        val info = it["client_info"] as Map<String, Any?>
        (info["android_client_info"] as Map<String, Any?>)["package_name"] == paket
    } ?: throw GradleException("${berkasFirebase.path} tidak memuat aplikasi Android $paket")
    @Suppress("UNCHECKED_CAST")
    val idAplikasi = (klien["client_info"] as Map<String, Any?>)["mobilesdk_app_id"] as String
    @Suppress("UNCHECKED_CAST")
    val kunciApi = (klien["api_key"] as List<Map<String, Any?>>).first()["current_key"] as String
    tujuan.resValue("string", "google_app_id", idAplikasi)
    tujuan.resValue("string", "gcm_defaultSenderId", proyek["project_number"].toString())
    tujuan.resValue("string", "google_api_key", kunciApi)
    tujuan.resValue("string", "google_crash_reporting_api_key", kunciApi)
    tujuan.resValue("string", "project_id", proyek["project_id"].toString())
    proyek["storage_bucket"]?.let { tujuan.resValue("string", "google_storage_bucket", it.toString()) }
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
        // applicationId diatur per varian (productFlavors di bawah).
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildFeatures {
        resValues = true
    }

    // Varian aplikasi. "global": Pintu Desa untuk semua desa (warga memilih desanya). Varian desa: nama merek, package id,
    // ikon (src/<varian>/res), Firebase (src/<varian>/google-services.json) dan alamat desa (varian/<varian>.json)
    // sendiri. Package id TIDAK bisa diganti setelah terbit di Play Store: pastikan final sebelum unggah pertama.
    flavorDimensions += "desa"
    productFlavors {
        create("global") {
            dimension = "desa"
            applicationId = "id.satima.satima"
            resValue("string", "app_name", "Pintu Desa")
            pasangFirebase(this, file("google-services.json"), "id.satima.satima")
        }
        create("mengwitani") {
            dimension = "desa"
            applicationId = "id.desa.mengwitani"
            resValue("string", "app_name", "Desa Mengwitani")
            pasangFirebase(this, file("src/mengwitani/google-services.json"), "id.desa.mengwitani")
        }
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
    // Tema AppCompat untuk dialog sidik jari / wajah (local_auth) di Android 8 ke bawah.
    implementation("androidx.appcompat:appcompat:1.7.1")
}
