plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Mot de passe de la clé de signature : lu dans la variable d'environnement
// BELLE_KEYSTORE_PASSWORD (secret GitHub). En local sans ce secret, on signe avec
// la clé debug pour pouvoir tester.
val belleStorePw: String? = System.getenv("BELLE_KEYSTORE_PASSWORD")

android {
    namespace = "com.rdvnaturebeaute.rdv_nature_beaute"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.rdvnaturebeaute.rdv_nature_beaute"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion // Firebase et ML Kit
        targetSdk = flutter.targetSdkVersion
        // Seulement les téléphones 64 bits (presque tous les Android récents) :
        // évite d'embarquer la détection de visage pour 4 types de processeurs (APK plus léger).
        ndk { abiFilters += listOf("arm64-v8a") }
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (belleStorePw != null) {
            create("belle") {
                storeFile = file("belle.keystore")
                storePassword = belleStorePw
                keyAlias = "belle"
                keyPassword = belleStorePw
            }
        }
    }

    buildTypes {
        release {
            // Clé permanente « belle » si le secret est présent (GitHub), sinon clé debug (tests locaux).
            signingConfig = if (belleStorePw != null) signingConfigs.getByName("belle") else signingConfigs.getByName("debug")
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
