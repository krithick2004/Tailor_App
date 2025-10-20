// Add required imports at the top
import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("com.google.gms.google-services")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Read local properties if available
val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    FileInputStream(localPropertiesFile).use { stream ->
        localProperties.load(stream)
    }
}

// Read Flutter version properties
val flutterVersionCode = localProperties.getProperty("flutter.versionCode")
val flutterVersionName = localProperties.getProperty("flutter.versionName")

// Read keystore properties if available
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { stream ->
         keystoreProperties.load(stream)
    }
}


android {
    namespace = "com.example.tailor_shop" // Ensure this matches your project
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }

    kotlinOptions {
        jvmTarget = "1.8"
    }

    // Define signingConfigs BEFORE buildTypes
    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String?
                keyPassword = keystoreProperties["keyPassword"] as String?
                storeFile = keystoreProperties["storeFile"]?.let { file(it as String) }
                storePassword = keystoreProperties["storePassword"] as String?
            } else if (System.getenv("CI") == null) {
                // If key.properties is missing locally, print a warning.
                // The release build type will need to handle this.
                 println("Warning: Release signing config (key.properties) not found.")
                 // DO NOT set signingConfig here. It belongs in buildTypes.
            }
        }
        // Implicitly includes 'debug' signing config
    }

    defaultConfig {
        applicationId = "com.example.tailor_shop" // Ensure this matches
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutterVersionCode?.toInt() ?: 1
        versionName = flutterVersionName ?: "1.0"
        multiDexEnabled = true
    }

    buildFeatures {
        buildConfig = true
    }

    buildTypes {
        release {
            // Reference the 'release' signing config defined above
            signingConfig = signingConfigs.getByName("release")

            // If key.properties doesn't exist AND not in CI, fall back to debug signing
            // This allows local `flutter run --release` or `flutter build apk --release`
            // to work without the actual release key, using debug keys instead.
            if (!keystorePropertiesFile.exists() && System.getenv("CI") == null) {
                signingConfig = signingConfigs.getByName("debug")
                 println("Using debug signing config for local release build.")
            }

            // Optional release settings:
            // isMinifyEnabled = true
            // proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
        debug {
            // Debug builds automatically use the debug signing config
            // No need to explicitly set signingConfig here
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    implementation(kotlin("stdlib-jdk8"))
    implementation("androidx.multidex:multidex:2.0.1")
    // Other dependencies...
}