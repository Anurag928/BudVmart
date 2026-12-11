"""Adds the Google services plugin and release signing to the generated Android project.
Runs in CI after `flutter create`. Each part only applies when its secret was provided."""
import os, re

NL = chr(10)

def read(p):
    return open(p).read() if os.path.exists(p) else None

def write(p, s):
    open(p, "w").write(s)

firebase = os.path.exists("android/app/google-services.json")
signing = os.path.exists("android/key.properties")

# ---- Google services plugin (needed for Firebase Auth, Firestore, push)
if firebase:
    for f, kts in (("android/settings.gradle.kts", True), ("android/settings.gradle", False)):
        s = read(f)
        if s is None:
            continue
        line = ('    id("com.google.gms.google-services") version "4.4.2" apply false' if kts
                else '    id "com.google.gms.google-services" version "4.4.2" apply false')
        s = re.sub(r"(?m)^plugins \{", "plugins {" + NL + line, s, count=1)
        write(f, s)
        break
    for f, kts in (("android/app/build.gradle.kts", True), ("android/app/build.gradle", False)):
        s = read(f)
        if s is None:
            continue
        line = '    id("com.google.gms.google-services")' if kts else '    id "com.google.gms.google-services"'
        s = re.sub(r"(?m)^plugins \{", "plugins {" + NL + line, s, count=1)
        write(f, s)
        break
    print("firebase plugin added")

# ---- release signing with the fixed key (so Google sign-in's SHA-1 always matches)
if signing:
    f = "android/app/build.gradle.kts"
    s = read(f)
    if s is not None:
        s = "import java.util.Properties" + NL + s
        props = (NL + "val keystoreProps = Properties().apply {" + NL +
                 '    val kf = rootProject.file("key.properties")' + NL +
                 "    if (kf.exists()) load(kf.inputStream())" + NL + "}" + NL)
        s = s.replace("android {", props + NL + "android {" + NL +
                      "    signingConfigs {" + NL +
                      '        create("release") {' + NL +
                      '            storeFile = file(keystoreProps.getProperty("storeFile"))' + NL +
                      '            storePassword = keystoreProps.getProperty("storePassword")' + NL +
                      '            keyAlias = keystoreProps.getProperty("keyAlias")' + NL +
                      '            keyPassword = keystoreProps.getProperty("keyPassword")' + NL +
                      "        }" + NL + "    }", 1)
        s = s.replace('signingConfig = signingConfigs.getByName("debug")', 'signingConfig = signingConfigs.getByName("release")')
        write(f, s)
        print("release signing added")
    else:
        print("WARNING: build.gradle.kts not found, signing skipped")

# ---- force a modern compileSdk on every plugin module (geocoding_android etc. ship with 33)
for f, kts in (("android/build.gradle.kts", True), ("android/build.gradle", False)):
    s = read(f)
    if s is None:
        continue
    if kts:
        block = ("subprojects {" + NL +
                 "    afterEvaluate {" + NL +
                 '        val ext = extensions.findByName("android")' + NL +
                 "        if (ext is com.android.build.gradle.BaseExtension) {" + NL +
                 "            ext.compileSdkVersion(35)" + NL +
                 "        }" + NL + "    }" + NL + "}" + NL + NL)
    else:
        block = ("subprojects {" + NL +
                 "    afterEvaluate { p ->" + NL +
                 "        if (p.hasProperty('android')) { p.android.compileSdkVersion 35 }" + NL +
                 "    }" + NL + "}" + NL + NL)
    write(f, block + s)
    print("compileSdk override added to", f)
    break
