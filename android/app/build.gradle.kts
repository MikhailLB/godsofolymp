import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// The google-services plugin is only wired up when the
// `google-services.json` file is present. This keeps the gray
// flow buildable on machines that have not yet provisioned a
// Firebase project (push notifications will be a no-op there).
val googleServicesJson = file("google-services.json")
if (googleServicesJson.exists()) {
    apply(plugin = "com.google.gms.google-services")
}

val keyPropsFile = rootProject.file("key.properties")
val keyProps = Properties()
val hasKeystore = keyPropsFile.exists()
if (hasKeystore) {
    keyProps.load(FileInputStream(keyPropsFile))
}

android {
    namespace = "com.kozkigames.godsofolymp"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.kozkigames.godsofolymp"
        minSdk = 26
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (hasKeystore) {
        signingConfigs {
            create("release") {
                keyAlias = keyProps["keyAlias"] as String
                keyPassword = keyProps["keyPassword"] as String
                storeFile = rootProject.file(keyProps["storeFile"] as String)
                storePassword = keyProps["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            isShrinkResources = false
            signingConfig = if (hasKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")

    // Required so AppsFlyer can read the Google Advertising ID (GAID).
    // Without it AppsFlyer logs ClassNotFoundException for
    // com.google.android.gms.ads.identifier.AdvertisingIdClient and
    // falls back to a degraded attribution path.
    implementation("com.google.android.gms:play-services-ads-identifier:18.2.0")

    // Required by AppsFlyer SDK for Play Install Referrer.
    implementation("com.android.installreferrer:installreferrer:2.2")
}

flutter {
    source = "../.."
}
