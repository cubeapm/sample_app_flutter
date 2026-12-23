buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        // The New Relic Gradle plugin. Keep its version the same as the New
        // Relic Android agent that newrelic_mobile uses.
        classpath("com.newrelic.agent.android:agent-gradle-plugin:7.8.6")
    }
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
