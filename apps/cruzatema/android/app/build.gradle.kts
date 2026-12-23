import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// --dart-define values reach Gradle as "dart-defines" (base64, comma
// separated).
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.map { String(Base64.getDecoder().decode(it)) }
        ?.mapNotNull { entry ->
            val i = entry.indexOf('=')
            if (i < 0) null else entry.substring(0, i) to entry.substring(i + 1)
        }
        ?.toMap()
        ?: emptyMap()

// AdMob App ID. Without ad units (lib/app/infrastructure/ad_units.dart)
// debug uses Google's test units and release keeps ads off, so Google's
// sample App ID is enough. Real units need the real App ID: real units
// with the sample App ID never fill.
val admobSampleAppId = "ca-app-pub-3940256099942544~3347511713"
val admobUnitsGiven =
    listOf("BANNER", "INTERSTITIAL", "REWARDED")
        .any { !dartDefines["ADMOB_${it}_ANDROID"].isNullOrBlank() }
val admobAppId: String =
    dartDefines["ADMOB_APP_ID_ANDROID"]?.takeIf { it.isNotBlank() }
        ?: if (admobUnitsGiven) {
            throw GradleException("ADMOB_*_ANDROID ad units without ADMOB_APP_ID_ANDROID")
        } else {
            admobSampleAppId
        }

// Play Store upload key, read from android/key.properties (outside git;
// template in android/key.properties.example). Without the file, release
// builds are signed with the debug key for local testing; a build with real
// ad units (a store build) requires it.
val keyProperties: Properties? =
    rootProject.file("key.properties").takeIf { it.exists() }?.let { file ->
        Properties().apply { file.inputStream().use { load(it) } }
    }
if (keyProperties != null) {
    val missing =
        listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
            .filter { keyProperties.getProperty(it).isNullOrBlank() }
    if (missing.isNotEmpty()) {
        throw GradleException("android/key.properties is missing: ${missing.joinToString()}")
    }
    val storeFile = rootProject.file(keyProperties.getProperty("storeFile"))
    if (!storeFile.exists()) {
        throw GradleException("Keystore not found: $storeFile")
    }
} else if (admobUnitsGiven) {
    throw GradleException("Store build (ad units given) without android/key.properties")
}

android {
    namespace = "br.com.geasoftware.cruzatema"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "br.com.geasoftware.cruzatema"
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
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    signingConfigs {
        if (keyProperties != null) {
            create("upload") {
                storeFile = rootProject.file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (keyProperties != null) "upload" else "debug")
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
