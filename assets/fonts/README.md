Optional: Vazirmatn font (https://github.com/rastikerdar/vazirmatn)

1. Run `bash tool/install_vazirmatn.sh` from the project root, OR copy these into
   this folder: Vazirmatn-Regular.ttf, Vazirmatn-Medium.ttf, Vazirmatn-Bold.ttf
2. Uncomment the `fonts:` block in pubspec.yaml (the script does this for you).
3. Run `flutter pub get`.

Until then the app uses the system/browser Persian font and everything still works.
