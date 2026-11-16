allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// SDK Android 37 di mesin pengembang terpasang sebagai folder "android-37.0"
// (penamaan baru dengan versi minor). Arahkan app & semua plugin ke sana.
// Hapus blok ini bila SDK 37 sudah terpasang sebagai "android-37".
subprojects {
    val useSdk37 = {
        extensions.findByType(com.android.build.api.dsl.CommonExtension::class.java)?.apply {
            compileSdk { version = release(37) { minorApiLevel = 0 } }
        }
    }
    // :app sudah diatur di app/build.gradle.kts.
    if (!state.executed) afterEvaluate { useSdk37() }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
