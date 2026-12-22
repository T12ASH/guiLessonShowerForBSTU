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
    val ktorVersion = "3.6.2"
    val ksoupVersion = "0.2.6"
    val serializationVersion = "1.8.1"
    val coroutinesVersion = "1.10.2"

    val nativeTargets = listOf(
        linuxX64(),
        mingwX64(),
        macosArm64(),
        androidNativeArm64(),
        androidNativeX64()
    )

    nativeTargets.forEach { target ->
        target.binaries {
            sharedLib {
                baseName = "teacher_api"
            }
        }
    }

    sourceSets {
        commonMain.dependencies {
            implementation("io.ktor:ktor-client-core:$ktorVersion")
            implementation("com.fleeksoft.ksoup:ksoup:$ksoupVersion")
            implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:$serializationVersion")
            implementation("org.jetbrains.kotlinx:kotlinx-coroutines-core:$coroutinesVersion")
        }

        linuxMain.dependencies {
            implementation("io.ktor:ktor-client-curl:$ktorVersion")
        }

        mingwMain.dependencies {
            implementation("io.ktor:ktor-client-winhttp:$ktorVersion")
        }

        macosMain.dependencies {
            implementation("io.ktor:ktor-client-darwin:$ktorVersion")
        }
    }
}
