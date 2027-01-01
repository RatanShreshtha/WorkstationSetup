#!/usr/bin/env bash
# Look up every package and Flathub ID in the playbook without installing them.
# Needs the repositories and the Flathub remote, so run the `repos` tag first.
set -euo pipefail

# Names come from two places: `*_packages` lists and `flatpaks_apps` in group_vars/all/,
# and literal names in dnf tasks. A templated dnf name must use a `*_packages` list.
# Captured in a variable so that a failure here stops the script.
names=$(python3 - <<'PY'
import re, sys, yaml
from pathlib import Path

found = set()


def walk(tasks, path):
    for task in tasks or []:
        for key in ("block", "rescue", "always"):
            walk(task.get(key), path)
        name = task.get("ansible.builtin.dnf", {}).get("name", [])
        for item in [name] if isinstance(name, str) else name:
            if item == "*" or re.search(r"system_rpmfusion_\w+_release", item):
                continue
            if "{{" not in item:
                found.add(("dnf", item))
            elif not re.search(r"_packages\b", item):
                sys.exit(f"::error::{path}: {item} is not a *_packages list")


for path in Path("group_vars/all").glob("*.yml"):
    for key, value in yaml.safe_load(path.read_text()).items():
        if key.endswith("_packages"):
            found.update(("dnf", i["package"] if isinstance(i, dict) else i) for i in value)
        elif key == "flatpaks_apps":
            found.update(("flathub", i) for i in value)
for path in Path("tasks").glob("*.yml"):
    walk(yaml.safe_load(path.read_text()), path)
# A moved file or a changed glob must not turn into a check of nothing.
if {kind for kind, _ in found} != {"dnf", "flathub"}:
    sys.exit("::error::Found no dnf or no Flathub names to check")
for kind, name in sorted(found):
    print(kind, name)
PY
)

missing=0

# Entries starting with @ are dnf groups, which repoquery does not look up.
for package in $(sed -n 's/^dnf \([^@].*\)/\1/p' <<<"$names"); do
  if [ -z "$(dnf -q repoquery "$package")" ]; then
    echo "::error::No dnf package named $package"
    missing=1
  fi
done

# --all includes end-of-life apps, which still install.
flathub=$(flatpak remote-ls flathub --app --all --columns=application)
for app in $(sed -n 's/^flathub //p' <<<"$names"); do
  if ! grep -qxF "$app" <<<"$flathub"; then
    echo "::error::No Flathub application named $app"
    missing=1
  fi
done

exit "$missing"
