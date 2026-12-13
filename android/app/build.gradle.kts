import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.firebase.crashlytics")
}

// Release signing: android/key.properties (never committed) points at the upload keystore.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

android {
    namespace = "com.vibra.social"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.vibra.social"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        resValue("string", "app_name", "Vibra")
        // Ads: the AdMob app ID (AndroidManifest's APPLICATION_ID). Google's sample app ID until the real
        // Android one is set here; ad units come from admin (config ads.units) or Google's test units.
        manifestPlaceholders["admobAppId"] = "ca-app-pub-3940256099942544~3347511713"
    }

    // resValue (the app name) is off by default in AGP 9.
    buildFeatures {
        resValues = true
    }

    signingConfigs {
        if (keyProperties.isNotEmpty()) {
            create("release") {
                keyAlias = keyProperties["keyAlias"] as String
                keyPassword = keyProperties["keyPassword"] as String
                storeFile = file(keyProperties["storeFile"] as String)
                storePassword = keyProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Without android/key.properties (local builds, CI debug), fall back to the debug key.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            // Firebase is set up from Env.app (no google-services.json), so the build has no Google App
            // ID to upload R8 mapping files with. The app's code is Dart: its traces come from the
            // Flutter plugin, not from mapping files.
            configure<com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension> {
                mappingFileUploadEnabled = false
            }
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
    // AN-03: ChatNotificationService extends the firebase_messaging plugin's service. Compile-only: the
    // plugin already ships Firebase Messaging (BOM from firebase_core's FirebaseSDKVersion); this only
    // lets the app's code see its classes, so the plugin's version is always the one that runs.
    compileOnly(platform("com.google.firebase:firebase-bom:35.2.0"))
    compileOnly("com.google.firebase:firebase-messaging")

    // Ads: AdMob mediation adapters (each network's SDK plus Google's adapter; versions must match the
    // google_mobile_ads plugin's play-services-ads 25.5.0). Networks are switched on, off and ordered in
    // the AdMob dashboard; the app only ever calls AdMob (lib/features/ads).
    implementation("com.facebook.android:audience-network-sdk:6.22.0")
    implementation("com.google.ads.mediation:facebook:6.22.0.1")
    implementation("com.unity3d.ads:unity-ads:4.21.0")
    implementation("com.google.ads.mediation:unity:4.21.0.0")
    implementation("com.inmobi.monetization:inmobi-ads-kotlin:11.5.0")
    implementation("com.google.ads.mediation:inmobi:11.5.0.0")
    implementation("com.google.ads.mediation:vungle:7.7.9.0")
}
