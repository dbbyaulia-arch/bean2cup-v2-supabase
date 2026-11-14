buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // Dependencies untuk Firebase Services
        classpath("com.google.gms:google-services:4.4.1")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// ============================================================================
// SETELAN STANDAR JALUR OUTPUT FLUTTER (BIAR BISA DI-RUN / DEBUG LANGSUNG)
// ============================================================================
rootProject.layout.buildDirectory.value(rootProject.layout.buildDirectory.dir("../../build").get())

subprojects {
    val newSubprojectBuildDir = rootProject.layout.buildDirectory.dir(project.name).get()
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

