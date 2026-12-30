#!/usr/bin/env bash
# Look up every package and Flathub ID in the role lists without installing them.
# Needs the repositories and the Flathub remote, so run the `repos` tag first.
set -euo pipefail

list() {
  python3 -c 'import sys, yaml
for path in sys.argv[1:]:
    for key, value in yaml.safe_load(open(path)).items():
        if key.endswith(("_packages", "_apps", "_languages", "_tools", "_editors", "_deps", "_fonts")):
            if key != "development_pipx_tools":
                print(*value, sep="\n")' "$@"
}

missing=0

# Entries starting with @ are dnf groups, which repoquery does not look up.
for package in $(list roles/{apps,desktop,development,shell}/defaults/main.yml | grep -v '^@'); do
  if [ -z "$(dnf -q repoquery "$package")" ]; then
    echo "::error::No dnf package named $package"
    missing=1
  fi
done

# --all includes end-of-life apps, which still install.
flathub=$(flatpak remote-ls flathub --app --all --columns=application)
for app in $(list roles/flatpaks/defaults/main.yml); do
  if ! grep -qxF "$app" <<<"$flathub"; then
    echo "::error::No Flathub application named $app"
    missing=1
  fi
done

exit "$missing"
