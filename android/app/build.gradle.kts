import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Google Play upload credentials live outside source control.
val keyFile = rootProject.file("key.properties")
val upload = Properties().apply {
    if (!System.getenv("CM_KEYSTORE_PATH").isNullOrBlank()) {
        // Keep Codemagic's signing identity in memory, outside the checkout.
        for ((property, variable) in mapOf(
            "storeFile" to "CM_KEYSTORE_PATH",
            "storePassword" to "CM_KEYSTORE_PASSWORD",
            "keyAlias" to "CM_KEY_ALIAS",
            "keyPassword" to "CM_KEY_PASSWORD",
        )) {
            System.getenv(variable)?.let { setProperty(property, it) }
        }
    } else if (keyFile.isFile) {
        keyFile.inputStream().use { load(it) }
    }
}
val uploadReady = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .all { !upload.getProperty(it).isNullOrBlank() }
if (gradle.startParameter.taskNames.any { it.endsWith("Release", ignoreCase = true) }) {
    check(uploadReady) { "Release signing requires a complete Codemagic signing identity or android/key.properties." }
}

android {
    namespace = "vn.vnedit.vnedit"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "vn.vnedit.vnedit"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 29
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (uploadReady) {
            create("upload") {
                storeFile = rootProject.file(upload.getProperty("storeFile"))
                storePassword = upload.getProperty("storePassword")
                keyAlias = upload.getProperty("keyAlias")
                keyPassword = upload.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("upload")
            ndk { debugSymbolLevel = "SYMBOL_TABLE" }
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
