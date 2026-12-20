import java.util.Base64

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

android {
    namespace = "br.com.geasoftware.cruzatema"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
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

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
