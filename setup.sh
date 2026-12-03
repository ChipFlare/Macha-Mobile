#!/usr/bin/env bash
# Builds the Macha APK. Needs Flutter installed (or run via GitHub Actions, see README).
set -e
flutter create --org com.macha --project-name macha --platforms android build_app
cp -r lib assets pubspec.yaml build_app/
rm -rf build_app/test
python3 - <<'PY'
import re,glob
m='build_app/android/app/src/main/AndroidManifest.xml'
s=open(m).read()
add='''<uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <queries>
        <intent><action android:name="android.speech.RecognitionService"/></intent>
        <intent><action android:name="android.intent.action.TTS_SERVICE"/></intent>
    </queries>
    <application'''
s=s.replace('<application',add,1)
s=s.replace('android:label="macha"','android:label="Macha"')
open(m,'w').write(s)
for g in glob.glob('build_app/android/app/build.gradle*'):
    t=open(g).read()
    t=t.replace('minSdk = flutter.minSdkVersion','minSdk = 24').replace('minSdkVersion flutter.minSdkVersion','minSdkVersion 24')
    open(g,'w').write(t)
PY
cd build_app
flutter pub get
dart run flutter_launcher_icons
flutter build apk --release
echo "APK: build_app/build/app/outputs/flutter-apk/app-release.apk"
