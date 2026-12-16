plugins {
    id("com.android.library") version "8.7.3"
    id("org.jetbrains.kotlin.android") version "2.1.21"
}
android {
    namespace = "com.miqass.media"
    compileSdk = 35
    defaultConfig { minSdk = 29 }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    kotlinOptions { jvmTarget = "17" }
}
// غيّر الرقم ليطابق إصدار Godot عندك
dependencies {
    compileOnly("org.godotengine:godot:4.6.0.stable")
    compileOnly("com.microsoft.onnxruntime:onnxruntime-android:1.19.2")
    compileOnly("com.alphacephei:vosk-android:0.3.47")
    compileOnly("com.google.mlkit:translate:17.0.3")
}
tasks.register<Copy>("install") {
    dependsOn("assembleRelease")
    from("build/outputs/aar/miqass-release.aar")
    into("../addons/miqass")
    rename { "miqass.aar" }
}
