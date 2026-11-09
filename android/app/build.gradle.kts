import java.io.File
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

// Identity is public configuration. The owner must finalize it before the first
// Play upload; namespace/MainActivity remain stable if applicationId changes.
val deadButtonApplicationId = providers.gradleProperty("deadButtonApplicationId")
    .orElse(providers.environmentVariable("DEAD_BUTTON_APPLICATION_ID"))
    .orElse("dev.nemeda.deadbutton")
    .get()
require(deadButtonApplicationId.matches(Regex("[A-Za-z][A-Za-z0-9_]*(\\.[A-Za-z][A-Za-z0-9_]*)+"))) {
    "Invalid applicationId; use at least two Java-style package segments."
}

// No automatic key.properties discovery, debug-key fallback, or in-repository
// keystores. Supplying credentials alone does not authorize release signing.
val repositoryDirectory = rootProject.projectDir.parentFile.canonicalFile
fun externalSigningFile(path: String, description: String): File {
    val supplied = File(path)
    require(supplied.isAbsolute) { "$description must use an absolute external path." }
    val canonical = supplied.canonicalFile
    require(!canonical.toPath().startsWith(repositoryDirectory.toPath())) {
        "$description must be outside the repository, including through symlinks."
    }
    require(canonical.isFile) { "$description must be an existing external file." }
    return canonical
}

val signingAuthorization = providers.environmentVariable("DEAD_BUTTON_RELEASE_SIGNING_AUTHORIZED").orNull
val signingPropertiesPath = providers.environmentVariable("DEAD_BUTTON_SIGNING_PROPERTIES").orNull
val signingEnvironment = mapOf(
    "storeFile" to providers.environmentVariable("DEAD_BUTTON_KEYSTORE").orNull,
    "storePassword" to providers.environmentVariable("DEAD_BUTTON_STORE_PASSWORD").orNull,
    "keyAlias" to providers.environmentVariable("DEAD_BUTTON_KEY_ALIAS").orNull,
    "keyPassword" to providers.environmentVariable("DEAD_BUTTON_KEY_PASSWORD").orNull,
)
val signingRequested = signingAuthorization != null || signingPropertiesPath != null ||
    signingEnvironment.values.any { it != null }
val ownerReleaseSigning = if (signingRequested) {
    require(signingAuthorization == "I_AUTHORIZE_RELEASE_SIGNING") {
        "Release signing requires explicit owner authorization; see docs/release/android-release.md."
    }
    val supplied = Properties()
    if (signingPropertiesPath != null) {
        require(signingEnvironment.values.all { it == null }) {
            "Use either the external signing properties file or signing environment values, not both."
        }
        val propertiesFile = externalSigningFile(signingPropertiesPath, "Signing properties")
        try {
            propertiesFile.inputStream().use { supplied.load(it) }
        } catch (_: Exception) {
            throw GradleException("Cannot read external signing properties.")
        }
        require(supplied.stringPropertyNames() == signingEnvironment.keys) {
            "External signing properties must contain exactly storeFile, storePassword, keyAlias, keyPassword."
        }
    } else {
        signingEnvironment.forEach { (name, value) ->
            require(!value.isNullOrBlank()) { "Release signing environment is incomplete." }
            supplied.setProperty(name, value)
        }
    }
    require(signingEnvironment.keys.all { !supplied.getProperty(it).isNullOrBlank() }) {
        "Release signing values must all be supplied explicitly."
    }
    val keystore = externalSigningFile(supplied.getProperty("storeFile"), "Upload keystore")
    require(!keystore.name.equals("debug.keystore", ignoreCase = true) &&
        !supplied.getProperty("keyAlias").equals("androiddebugkey", ignoreCase = true)) {
        "Android debug signing keys cannot be used for a release."
    }
    supplied.setProperty("storeFile", keystore.path)
    supplied
} else {
    null
}

android {
    namespace = "dev.nemeda.deadbutton"
    // Google Play mobile submissions require API 36 from 2026-08-31.
    // Policy sources and retrieval dates: docs/release/target-api.md.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = deadButtonApplicationId
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (ownerReleaseSigning != null) {
        signingConfigs {
            create("ownerRelease") {
                storeFile = file(ownerReleaseSigning.getProperty("storeFile"))
                storePassword = ownerReleaseSigning.getProperty("storePassword")
                keyAlias = ownerReleaseSigning.getProperty("keyAlias")
                keyPassword = ownerReleaseSigning.getProperty("keyPassword")
            }
        }
    }
    buildTypes {
        getByName("release") {
            // An unsigned AAB is the default review artifact and cannot be
            // submitted to Play until the owner separately authorizes signing.
            signingConfig = signingConfigs.findByName("ownerRelease")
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
