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
// ==============================================================================
// SUNTIKAN SAKTI ULTIMATE: FIX NAMESPACE, FIX MANIFEST, & SINKRONISASI TOTAL JVM TARGET
// ==============================================================================
subprojects {
    val fixLegacyPluginAction = {
        // 1. Otomatis: Hapus Atribut package="..." di AndroidManifest.xml Modul Lama (Fix AGP 8+)
        val manifestFile = project.projectDir.resolve("src/main/AndroidManifest.xml")
        if (manifestFile.exists()) {
            try {
                var content = manifestFile.readText()
                if (content.contains("package=")) {
                    content = content.replace(Regex("""package\s*=\s*"[^"]*""""), "")
                    manifestFile.writeText(content)
                }
            } catch (ignored: Exception) {}
        }

        // 2. Otomatis: Suntikkan namespace baru ke build.gradle secara dinamis jika kosong
        extensions.findByName("android")?.let { androidExtension ->
            try {
                val getNamespace = androidExtension.javaClass.getMethod("getNamespace")
                val setNamespace = androidExtension.javaClass.getMethod("setNamespace", String::class.java)
                if (getNamespace.invoke(androidExtension) == null) {
                    val safeName = project.name.replace("-", "_")
                    setNamespace.invoke(androidExtension, "com.example.$safeName")
                }
            } catch (ignored: Exception) {}
        }
    }

    // Manajemen Urutan Awal
    if (project.state.executed) {
        fixLegacyPluginAction()
    } else {
        project.afterEvaluate {
            fixLegacyPluginAction()
        }
    }
}

tasks.register("testNamespace") {
    doLast {
        subprojects {
            val androidExt = extensions.findByName("android")
            if (androidExt != null) {
                try {
                    val getNamespace = androidExt.javaClass.getMethod("getNamespace")
                    val ns = getNamespace.invoke(androidExt)
                    println("Project ${project.name} namespace: $ns")
                } catch (e: Exception) {
                    println("Project ${project.name} ERROR: ${e.message}")
                }
            } else {
                println("Project ${project.name} no android extension")
            }
        }
    }
}

// 3. BOM NUKLIR LIFECYCLE: Berjalan Paling Akhir Setelah Seluruh afterEvaluate Selesai Mengeksekusi Kode Nakal
gradle.projectsEvaluated {
    rootProject.subprojects {
        // Paksa CompileOptions Android Mengunci Java 17 (Bypass Override dari Plugin Manapun)
        extensions.findByName("android")?.let { androidExtension ->
            try {
                val compileOptions = androidExtension.javaClass.getMethod("getCompileOptions").invoke(androidExtension)
                val javaVersionClass = Class.forName("org.gradle.api.JavaVersion")
                val version17 = javaVersionClass.getField("VERSION_17").get(null)
                
                compileOptions.javaClass.methods.forEach { method ->
                    if (method.name == "setSourceCompatibility" && method.parameterCount == 1) {
                        try { method.invoke(compileOptions, version17) } catch(e: Exception) { try { method.invoke(compileOptions, "17") } catch(ex: Exception) {} }
                    }
                    if (method.name == "setTargetCompatibility" && method.parameterCount == 1) {
                        try { method.invoke(compileOptions, version17) } catch(e: Exception) { try { method.invoke(compileOptions, "17") } catch(ex: Exception) {} }
                    }
                }
            } catch (ignored: Exception) {}
        }

        // Paksa Seluruh Opsi Kompilasi Kotlin Mengunci JVM Target 17 Secara Seragam
        tasks.configureEach {
            if (this.javaClass.name.contains("KotlinCompile")) {
                try {
                    val kotlinOptions = this.javaClass.getMethod("getKotlinOptions").invoke(this)
                    kotlinOptions.javaClass.getMethod("setJvmTarget", String::class.java).invoke(kotlinOptions, "17")
                } catch (ignored: Exception) {}
            }
        }
    }
}