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

// Future-proof: inject namespace for any legacy library plugins missing one
subprojects {
    val configureNamespaceForProject = { proj: Project ->
        val android = proj.extensions.findByName("android")
        if (android != null) {
            val getNamespaceMethod = android.javaClass.methods.firstOrNull { it.name == "getNamespace" }
            val setNamespaceMethod = android.javaClass.methods.firstOrNull { it.name == "setNamespace" }
            if (getNamespaceMethod != null && setNamespaceMethod != null) {
                val currentNamespace = getNamespaceMethod.invoke(android)
                if (currentNamespace == null) {
                    val pkgName = proj.name.replace("_", "").replace("-", "")
                    setNamespaceMethod.invoke(android, "com.example.eventure.$pkgName")
                }
            }
        }
    }

    plugins.withId("com.android.library") {
        configureNamespaceForProject(project)
    }
    plugins.withId("com.android.application") {
        configureNamespaceForProject(project)
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
