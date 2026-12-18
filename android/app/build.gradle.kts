import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Permanent signing (since the FIRST build): the sandbox/CI debug key is
// ephemeral, so updates must be signed with the stored keystore or Android
// refuses to install them ("App not installed"). Keystore + credentials live
// OUTSIDE the repo: ~/workspace/tools/aviksprocarexplorer.jks and
// ~/workspace/tools/aviksprocarexplorer-signing.properties (see SIGNING.md).
// When the properties file is absent (e.g. a fresh clone elsewhere), builds
// fall back to the debug key so the project still compiles.
// NOTE: the Gradle JVM's user.home is the passwd home (/root here), NOT
// $HOME — so probe several candidate locations for the tools directory.
val toolsDir = listOf(
    File(System.getenv("HOME") ?: "", "workspace/tools"),
    File("/home/hatch/workspace/tools"),
    File(System.getProperty("user.home"), "workspace/tools")
).firstOrNull {
    File(it, "aviksprocarexplorer-signing.properties").exists()
}
val signingProps = Properties()
val hasStableKey = toolsDir != null
if (hasStableKey) {
    signingProps.load(
        FileInputStream(File(toolsDir, "aviksprocarexplorer-signing.properties")))
}

android {
    namespace = "ca.avikspro.carexplorer"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    signingConfigs {
        if (hasStableKey) {
            create("stable") {
                storeFile = File(toolsDir, signingProps.getProperty("storeFile"))
                storePassword = signingProps.getProperty("storePassword")
                keyAlias = signingProps.getProperty("keyAlias")
                keyPassword = signingProps.getProperty("keyPassword")
            }
        }
    }

    defaultConfig {
        applicationId = "ca.avikspro.carexplorer"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        debug {
            if (hasStableKey) {
                signingConfig = signingConfigs.getByName("stable")
            }
        }
        release {
            signingConfig = if (hasStableKey) {
                signingConfigs.getByName("stable")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}
