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
    if (project.name != "app") {
        afterEvaluate {
            if (project.plugins.hasPlugin("com.android.library")) {
                val appSdk = rootProject.project(":app")
                    .extensions
                    .findByType(com.android.build.api.dsl.ApplicationExtension::class.java)
                    ?.compileSdk
                if (appSdk != null) {
                    project.extensions
                        .findByType(com.android.build.api.dsl.LibraryExtension::class.java)
                        ?.compileSdk = appSdk
                }
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
