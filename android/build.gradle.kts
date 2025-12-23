plugins {
    // Android залишаємо (версію 8.9.1, яку ми виправили минулого разу)
    id("com.android.application") version "8.9.1" apply false

    // Google Services залишаємо (це для бази даних)
    id("com.google.gms.google-services") version "4.4.2" apply false

    // РЯДОК З KOTLIN - ВИДАЛЯЄМО ПОВНІСТЮ. ВІН ТУТ НЕ ТРЕБА.
}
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
