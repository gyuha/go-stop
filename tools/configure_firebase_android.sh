#!/usr/bin/env bash
# Run after Project > Install Android Build Template in Godot 4.7.2.
set -euo pipefail
cd "$(dirname "$0")/.."
file=android/build/build.gradle
if [[ ! -f "$file" ]]; then
  echo 'Install the Android build template in Godot first.' >&2
  exit 1
fi
node - "$file" <<'JS'
const fs = require('fs');
const file = process.argv[2];
let gradle = fs.readFileSync(file, 'utf8');
const marker = "classpath 'com.google.gms:google-services:4.4.4'";
if (!gradle.includes(marker)) {
  gradle = "buildscript {\n    repositories { google(); mavenCentral() }\n    dependencies { " + marker + " }\n}\n" + gradle;
}
const apply = "apply plugin: 'com.google.gms.google-services'";
if (!gradle.includes(apply)) gradle += '\n' + apply + '\n';
fs.writeFileSync(file, gradle);
JS
printf 'Firebase Google Services Gradle plugin configured.\n'
