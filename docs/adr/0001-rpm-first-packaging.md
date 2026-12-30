# 1. RPM-first packaging over Flatpak-first

Status: accepted
Date: 2026-12-26
Context: playbook refresh, [spec](../../.scratch/playbook-refresh/spec.md)

## Context

The playbook installs an application set on a Fedora 45 workstation. The guide it takes
inspiration from, the Fedora 45 Post Install Guide, recommends Flatpak for most desktop software.
Flatpaks sandbox applications, ship their own runtimes, and update independently of `dnf`. RPMs
share the system libraries and integrate with the rest of the machine.

## Decision

Install from `dnf` whenever an enabled repository has the package. Use Flathub only for GUI
applications with no RPM package, or applications already in daily use as Flatpaks. Never install
one application from both sources.

Command line tools are always RPMs: pipx and corepack shims live on the user's `PATH` next to RPM
binaries, and a Flatpak command line tool would not.

## Consequences

- Duplicate installs cannot drift apart, and `dnf` keeps GUI and CLI software on one update path.
- Some applications stay Flatpak for one of two reasons, and the machine therefore runs both
  mechanisms: no Fedora package exists (VS Code, Zed), or the application is already in daily use
  as a Flatpak (GIMP, Inkscape, Blender, FreeCAD, VLC, which do have RPMs). Moving a working
  application to a second packaging form would split its data and settings, so the reason is
  recorded per application rather than assumed from what the repositories carry.
- The COPR repositories for `ghostty` and `starship` become a playbook dependency. A COPR is a
  smaller trust surface than a Flatpak runtime per application, but larger than plain Fedora.
- Terra is also a dependency, for OpenLogi and the Nerd Fonts. It overlaps with Fedora, so it is
  limited to the package names in `system_terra_packages`. Applications already in use as
  Flatpaks stay Flatpaks even where Terra has an RPM.
- The playbook gains an ordering constraint: repositories must be enabled before any package
  task, which is why `system` runs first.
- Reversing this decision later means rewriting every package task and reconciling applications
  that would then exist in both forms.
