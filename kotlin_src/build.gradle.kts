plugins {
    kotlin("multiplatform") version "2.5.0"
    kotlin("plugin.serialization") version "2.5.0"
}

group = "org.bstu.teacherapi"
version = "1.0.0"

repositories {
    mavenCentral()
}

kotlin {
    val ksoupVersion = "0.2.6"
    val serializationVersion = "1.8.1"

    val nativeTargets = listOf(
        linuxX64(),
        mingwX64(),
        macosArm64(),
        androidNativeArm64(),
        androidNativeX64()
    )

    nativeTargets.forEach { target ->
        target.binaries {
            staticLib {
                baseName = "teacher_api"
            }
        }
    }

    sourceSets {
        commonMain.dependencies {
            implementation("com.fleeksoft.ksoup:ksoup:$ksoupVersion")
            implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:$serializationVersion")
        }
    }
}
