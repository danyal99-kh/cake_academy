#!/usr/bin/env bash
# Downloads Vazirmatn into assets/fonts/ and enables it in pubspec.yaml.
# Needs internet + curl. If a URL ever changes, download the three files
# manually from https://github.com/rastikerdar/vazirmatn and copy them there.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p assets/fonts
base="https://github.com/rastikerdar/vazirmatn/raw/master/fonts/ttf"
for f in Regular Medium Bold; do
  echo "Downloading Vazirmatn-$f.ttf ..."
  curl -fL "$base/Vazirmatn-$f.ttf" -o "assets/fonts/Vazirmatn-$f.ttf"
done
# Uncomment the font block in pubspec.yaml
python3 - <<'PY'
import re
p = "pubspec.yaml"
lines = open(p, encoding="utf-8").read().split("\n")
out, on = [], False
for l in lines:
    if l.strip() == "# fonts:":
        on = True
    if on and l.startswith("  #"):
        l = "  " + l[3:] if l.startswith("  # ") else l
        l = re.sub(r"^   ", "  ", l)
    out.append(l)
open(p, "w", encoding="utf-8").write("\n".join(out))
PY
echo "Done. Now run: flutter pub get"
