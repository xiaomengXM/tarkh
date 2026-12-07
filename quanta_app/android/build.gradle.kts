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

// 在 GitHub Actions 上，image_picker 的 lintVitalAnalyzeRelease 会因 lint 自身的
// CommentDetector 在 JDK 17 下崩溃（属于工具 bug，与业务代码无关），
// 因此 release 打包时关闭各 Android 子项目的 lint 检查。
subprojects {
    plugins.withId("com.android.library") {
        extensions.configure<com.android.build.api.dsl.LibraryExtension>("android") {
            lint {
                checkReleaseBuilds = false
                abortOnError = false
            }
        }
    }
}
