import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

// Credentials are local to the developer's computer, never in source control.
val signingFile = rootProject.file("key.properties")
val signingProperties = Properties()
if (signingFile.isFile) {
    signingFile.inputStream().use { signingProperties.load(it) }
}
val signingKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val signingComplete = signingKeys.all { !signingProperties.getProperty(it).isNullOrBlank() }
val uploadKeystore = signingProperties.getProperty("storeFile")
    ?.takeIf { it.isNotBlank() }?.let { rootProject.file(it) }
val releaseSigningReady = signingComplete && uploadKeystore?.isFile == true

android {
    namespace = "com.srtriste.meu_oficio"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.srtriste.meu_oficio"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseSigningReady) {
            create("upload") {
                storeFile = uploadKeystore!!
                storePassword = signingProperties.getProperty("storePassword")
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Never fall back to debug signing for publication.
            if (releaseSigningReady) {
                signingConfig = signingConfigs.getByName("upload")
            }
        }
    }
}

// Also reject direct Gradle release tasks, not only the Windows helper.
gradle.taskGraph.whenReady {
    if (!releaseSigningReady && allTasks.any {
            it.project == project && it.name.contains("release", ignoreCase = true)
        }) {
        throw GradleException(
            "Release exige android/key.properties e um keystore de upload valido. " +
                "Consulte docs/PUBLICACAO_PLAY_STORE.md."
        )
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
