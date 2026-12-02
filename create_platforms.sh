#!/usr/bin/env sh
set -e
# Run from a machine with Flutter SDK installed. Generates android/ios/web runners.
# Back up the files we wrote so `flutter create` cannot replace them with templates.
for f in pubspec.yaml lib/main.dart test/widget_test.dart; do
  cp "$f" "$f.bak"
done

flutter create --project-name ultra_edits --org com.example .

for f in pubspec.yaml lib/main.dart test/widget_test.dart; do
  mv "$f.bak" "$f"
done

flutter pub get
