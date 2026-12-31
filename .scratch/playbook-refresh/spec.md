# Playbook refresh: Fedora 45 workstation, ready for daily use

Status: historical. It is not kept up to date; the role lists and `docs/adr/` are current.
Destination: a spec you can act on. Implementing the roles is a separate step, done against this spec.

## Scope

Rebuild this Ansible playbook so a fresh Fedora 45 Workstation install on the target laptop
becomes your main machine with one run: repos, drivers, codecs, apps, dev tooling, shell and
desktop settings.

The target is the Dell Inspiron 16 Plus 7630 (i7-13700H, Intel Iris Xe + RTX 4060, Intel AX211
Wi-Fi, Elan fingerprint reader, LUKS + btrfs, GNOME on Wayland). Hardware steps are gated so the
same playbook also runs cleanly in a VM with no NVIDIA, no NVIDIA kernel module work, and no
Secure Boot handling.

Inspiration: <https://github.com/devangshekhawat/Fedora-45-Post-Install-Guide>. The guide is a
source of drivers, codecs and system tweaks. It is *not* the app list, and its Flatpak-first bias
is deliberately rejected (see Decisions).

## Decisions

| # | Decision |
| --- | --- |
| D1 | One `site.yml`, roles split by concern, one tag per role plus fine-grained task tags. Idempotent throughout. |
| D2 | **RPM-first packaging.** Use an RPM when an enabled repo has it; Flatpak only for GUI apps with no RPM, or ones already used as Flatpak. Never both for one app. |
| D3 | The app list is derived from what is installed on the target laptop today, with the guide used only for additions. Nothing in active use is removed silently; the keep/drop table below is the review surface. |
| D4 | Global `npm`/`pip` installs are replaced by `corepack` (pnpm/yarn on demand) and `pipx` (CLI Python tools). |
| D5 | Dotfiles owned by the playbook: `config.fish`, `starship.toml`, `ghostty` config, `git` config (name/email only), `neovim` via LazyVim starter + committed `lazy-lock.json`. |
| D6 | Desktop settings are a curated `dconf` set plus RPM-packaged GNOME extensions. No theming, icon packs, or wallpaper packs. |
| D7 | `akmod-nvidia`, CUDA, VA-API, `openh264`, `fprintd`, `thermald` are installed by the playbook. Secure Boot MOK enrollment stays a documented manual step. |
| D8 | Verification: `--check --diff`, then two real runs in a Fedora 45 VM, hardware steps proven on the laptop. CI runs `--syntax-check` + `ansible-lint`. |

## Repository layout

```text
site.yml                        # one play per role, in dependency order
inventory                       # workstation (local); test host for the VM
group_vars/all.yml              # defaults, incl. every hardware flag = false
host_vars/laptop.yml        # this laptop's hardware flags + identity vars
roles/
  system/                       # update, dnf repos, codecs, firmware, hostname
  drivers/                      # nvidia, intel va-api, fingerprint, power
  development/                  # dev groups, languages, cli tools, pipx, corepack, editors
  apps/                         # RPM desktop apps
  flatpaks/                     # GUI apps from Flathub
  desktop/                      # GNOME packages, extensions, dconf, autostart, firewall
  shell/                        # fish, starship, ghostty, nvim, git (was: configure)
```

Removed: `roles/wallpapers/`, `roles/multimedia/templates/torbrowser.j2`, the old `configure`
role name, and every tag of a deleted task.

### Play order

`system → drivers → development → apps → flatpaks → desktop → shell`

`system` runs first so RPM Fusion, Flathub, COPR and Terra exist before anything installs from
them. `shell` runs last so it can set fish as the login shell and lay down dotfiles over installed
packages.

## Tags

| Role tag | Task tags |
| --- | --- |
| `system` | `update`, `repos`, `codecs`, `firmware`, `hostname` |
| `drivers` | `nvidia`, `vaapi`, `fingerprint`, `power` |
| `development` | `dev_deps`, `programming_lang`, `cli_tools`, `editors`, `pipx`, `corepack` |
| `apps` | `apps` |
| `flatpaks` | `flatpaks` |
| `desktop` | `desktop_pkgs`, `extensions`, `dconf`, `autostart`, `firewall` |
| `shell` | `fish`, `starship`, `ghostty`, `nvim`, `git` |

`README.md` gets the regenerated `--list-tags` output, replacing the hand-maintained table.

## Hardware gating (resolves the gating question)

Facts come from variables, not from `lspci` parsing at runtime. `group_vars/all.yml` declares every
flag false; `host_vars/laptop.yml` turns on what this laptop has:

```yaml
# host_vars/laptop.yml
workstation_nvidia: true      # RTX 4060 -> akmod-nvidia, cuda, power
workstation_intel_gpu: true   # Iris Xe  -> intel-media-driver, libva
workstation_fingerprint: true # Elan reader -> fprintd, enroll manually
workstation_laptop: true      # thermald, power tuning, battery tweaks
workstation_hostname: tesseract
workstation_git_name: "Ratan Shreshtha"
workstation_git_email: "ratan.shreshtha@gmail.com"
```

A VM host inherits the all-false defaults and installs none of it. Each hardware task carries
`when: workstation_nvidia | bool`, so `--skip-tags nvidia` also works for a partial run.
`lspci` auto-detection is rejected: it is fragile under `--check` and makes a run on the laptop
depend on whether the NVIDIA module happens to be loaded.

## RPM-first packaging and repositories (resolves the Flatpak-module question)

`system` adds, in order, and all idempotently:

- RPM Fusion free + nonfree release packages, plus `rpmfusion-{free,nonfree}-appstream-data`
- Flathub remote via `community.general.flatpak_remote` (`state: present`), and
  `flatpak remote-modify --disable fedora`
- COPRs the tools actually need: `scottames/ghostty`, `atim/starship` (`community.general.copr`)
- Terra, which carries `zed` (`terra-release` package)

Flatpak app installs use `community.general.flatpak` with `method: system`, `state: present`.
This replaces today's `command: flatpak install --assumeyes ...` tasks, which report `changed` on
every run. DNF package installs use `ansible.builtin.dnf` with list-valued `name`.

## Keep / drop table

Live review surface for D3. `keep` means it stays in the playbook; `drop` means it is removed
from the roles (never uninstalled from the machine).

### Kept: tooling already in daily use (RPM)

`fish` `ghostty` `alacritty` `neovim` `nodejs` `cargo` `rust` `go` `elixir`
`java-25-openjdk` `gh` `lazygit` `git-delta` `tldr` `zoxide` `fd-find` `ripgrep` `fzf` `bat`
`lsd` `du-dust` `duf` `hyperfine` `jq` `yq` `tree` `starship` `fastfetch` `btop`
`mission-center` `lm_sensors` `yt-dlp` `7zip` `unzip` `unrar` `fuse-libs`
`mediawriter` `rpi-imager` `ptyxis` `papers` `gnome-tweaks` `gnome-boxes` `podman` `toolbox`
`libreoffice` `hunspell-en` `hunspell-hi` `ibus-typing-booster`
`gnome-shell-extension-{dash-to-dock,gsconnect,background-logo,just-perfection,blur-my-shell,caffeine,appindicator}`
`nautilus-python` `fprintd-pam` `thermald` `intel-lpmd` `irqbalance`

`starship` and `ghostty` come from their COPRs; `bat` is added because `config.fish` already
depends on it and it is currently missing.

### Kept: Flatpaks already installed (Flathub)

`com.visualstudio.code` `dev.zed.Zed` `com.bitwarden.desktop` `net.cozic.joplin_desktop`
`org.gimp.GIMP` `org.inkscape.Inkscape` `org.blender.Blender` `org.freecad.FreeCAD`
`org.videolan.VLC` `org.signal.Signal` `org.torproject.torbrowser-launcher`
`com.dropbox.Client` `it.mijorus.gearlever` `org.gnome.Extensions` `net.nokyan.Resources`
`io.podman_desktop.PodmanDesktop` `app.drey.Dialect` `app.drey.EarTag` `app.drey.Warp`
`com.github.huluti.Curtail` `com.github.jeromerobert.pdfarranger` `com.jeffser.Alpaca`
`com.orcaslicer.OrcaSlicer` `cz.bugsy.roster` `de.haeckerfelix.Fragments`
`de.haeckerfelix.Shortwave` `dev.mufeed.Wordbook` `info.febvre.Komikku`
`io.github.alainm23.planify` `io.github.shonebinu.Brief` `io.github.wartybix.Constrict`
`io.gitlab.adhami3310.Converter` `io.gitlab.liferooter.TextPieces`
`io.gitlab.theevilskeleton.Upscaler` `org.gaphor.Gaphor` `org.gnome.Polari`
`org.gnome.Solanum` `org.gnome.World.Iotas` `org.jellyfin.JellyfinDesktop`
`org.nickvision.tubeconverter` `re.sonny.Tangram` `com.github.geigi.cozy`

### Dropped: deprecated or absent

| Old entry | Why | Replacement |
| --- | --- | --- |
| `exa` | gone | `eza` |
| `youtube-dl` | gone | `yt-dlp` |
| `java-openjdk`, `icedtea-web` | renamed / dead | `java-25-openjdk` |
| `python-devel` | renamed | `python3-devel` |
| `pipenv`, `python-language-server`, `vue-language-server`, `coala-bears` | unmaintained | `pipx` + `corepack` |
| global npm: `yarn` `bower` `grunt` `gulp` `mocha` `forever` `newman` `@vue/cli` `n` | obsolete pattern | `corepack`, `fnm` not needed |
| `nuntius`, `labyrinth` | not in repos, abandoned | none |
| `powertop` | guide marks deprecated | `tuned` / `power-profiles-daemon` (default) |
| `python-libguestfs`, `libselinux-python`, `guestfs-browser`, `virt-top` | dated, unused | none |
| `tilix` | superseded by user's terminals | `ptyxis`, `ghostty`, `alacritty` |
| `Skype`, `Riot`, `AppEditor` | dead apps | `Element` as Flatpak only if you ask for it |
| `GeoGebra`, `Postman`, `Deluge`, `Picard`, `Shotwell` | not installed, unused | `Loupe`/`Snapshot` already default |
| `f25`–`f30` background packs | years obsolete | `fedora-workstation-backgrounds` |
| `gnome-shell-extension-pomodoro`, `OnionShare`, GNOME Podcasts Flatpak | unused, or RPM duplicate | `org.gnome.Podcasts` Flatpak kept |

## Role outlines

### `system`
- `update`: `dnf` upgrade of all packages
- `repos`: RPM Fusion, appstream data, Flathub remote + disable `fedora`, COPRs, Terra
- `codecs`: `dnf swap ffmpeg-free ffmpeg --allowerasing` (no-op where already swapped),
  `@multimedia` group with `install_weak_deps=False`, `@sound-and-video` group,
  `gstreamer1-plugin-openh264`, `mozilla-openh264`, `fedora-cisco-openh264` repo enabled
- `firmware`: `fwupdmgr refresh --force` + `get-updates`, `update` (tag runs only when asked)
- `hostname`: `hostnamectl set-hostname {{ workstation_hostname }}`

### `drivers`
- `nvidia`: `akmod-nvidia`, `xorg-x11-drv-nvidia-cuda`, `xorg-x11-drv-nvidia-power`,
  `nvidia-settings`; then poll `modinfo -F version nvidia` until the module builds (max ~10 min),
  never reboot the machine
- `vaapi`: `libva libva-utils ffmpeg-libs intel-media-driver libva-intel-driver`, swap the
  `libva-intel-media-driver` compatibility package
- `fingerprint`: `fprintd fprintd-pam`; enrollment documented, not automated
- `power`: `thermald intel-lpmd irqbalance` (laptop flag), leave `tuned` defaults alone

### `development`
- `dev_deps`: 32-bit compat libs, `@Development Tools`, `@C Development Tools and Libraries`,
  `android-tools`, `usbutils`, `python3-devel`, `python3-pip`, `dnf5-plugins`, `git`
- `programming_lang`: `nodejs` `go` `rust` `cargo` `elixir` `java-25-openjdk`
- `cli_tools`: the tooling list above
- `editors`: `neovim` `ghostty` `alacritty` (VS Code and Zed stay Flatpak)
- `pipx`: `pipx` itself, then `httpie isort mypy flake8 black` as pipx apps
- `corepack`: `corepack enable` so `pnpm`/`yarn` come from `packageManager` fields

### `apps`
RPM desktop apps from the keep list: `mediawriter`, `rpi-imager`, `ptyxis`, `papers`,
`gnome-tweaks`, `gnome-boxes`, `podman`, `toolbox`, `libreoffice`, `lm_sensors`, `btop`,
`mission-center`, `fastfetch`, `7zip`, `unzip`, `unrar`, `fuse-libs`, `yt-dlp`,
`hunspell-en`, `hunspell-hi`, `ibus-typing-booster`.

### `flatpaks`
The Flatpak list above, one `community.general.flatpak` task with a list of app IDs.

### `desktop`
- `desktop_pkgs`: GNOME extensions from the keep list, `nautilus-python`, `gnome-tweaks`
- `extensions`: enable them non-interactively via `gnome-extensions enable` (per-user, `become_user`)
- `dconf`: battery percentage, weekday clock, `favorite-apps`, disabled software search provider,
  and the "no window effects/slow animations" defaults you already run
- `autostart`: GNOME Software autostart file with `X-GNOME-Autostart-enabled=false`
- `firewall`: `firewall-cmd --permanent --add-service=kdeconnect` for GSConnect

### `shell`
- `fish`: install `fish`, set it as `{{ user }}`'s login shell
- `starship`: install from COPR, copy `starship.toml`
- `ghostty`: copy the ghostty config to `~/.config/ghostty/config`
- `nvim`: clone `<https://github.com/LazyVim/starter>` to `~/.config/nvim` only when absent,
  then restore the committed `lazy-lock.json`; run `nvim --headless "+Lazy! sync" +qa` to install
  plugins
- `git`: write `~/.gitconfig` from `workstation_git_name` / `workstation_git_email` (no tokens)

## Verification (resolves the VM question)

1. `ansible-playbook -i inventory site.yml --syntax-check`
2. `ansible-lint` clean
3. In a Fedora 45 Workstation VM (GNOME Boxes, snapshot `fresh`): `--check --diff`, then a real
   run, then a second real run that must report `changed=0`. Hardware flags stay false.
4. On the laptop: `--check --diff` first, then the real run, then a rerun expecting `changed=0`.
5. CI: `.github/workflows/lint.yml` runs `--syntax-check` and `ansible-lint` on push and PR.

## Definition of done

- A fresh Fedora 45 VM finishes a run with no failures, and a second run reports no changes.
- The laptop run produces NVIDIA drivers, VA-API, codecs, apps, dotfiles, extensions and desktop
  settings, and a second run reports no changes.
- `README.md` documents the requirement (`-e user=...` stays), the flags in
  `host_vars/laptop.yml`, the manual Secure Boot/MOK step, and the manual fingerprint
  enrollment step, with the tags table regenerated from `--list-tags`.
- No deprecated package, npm global, pip global, or wallpaper pack remains in any role.

## Deviations from this spec

Recorded when the roles were written, so the spec stays the plan and this section stays the
record of where the code went further.

| Spec said | Built as | Why |
| --- | --- | --- |
| Add the Terra repository | Not added | Its only use was `zed`, which is kept as a Flatpak, so an unsigned third-party repo bought nothing |
| Copy the ghostty config | Package only | The live file is generated by Gogh and points at a theme directory |
| Enable extensions with `gnome-extensions enable` | Set through `dconf` | The CLI needs a live GNOME session; the playbook has none |
| `favorite-apps` and colour scheme in dconf | Left unset | Per-user choices the playbook cannot infer |
| Enable the OpenH264 repository | Not needed | The repository is already enabled, and no `.repo` file exists to edit |
| Global `corepack enable` | `nodejs-corepack` package | The package ships the `pnpm`/`yarn` shims; `nodejs` does not ship `corepack` |
| Install LazyVim unconditionally | Only when no config exists | Re-cloning into an existing config fails, and overwriting it destroys edits |
| Rewrite `~/.gitconfig` from a template | Set only `user.name` and `user.email` | A template would erase aliases, delta settings and credential helpers |
| Enable COPRs with `community.general.copr` | `dnf copr enable` | The module needs dnf4 Python bindings, which Fedora 45 no longer ships |
| `mission-center` as an RPM | `io.missioncenter.MissionCenter` Flatpak | Fedora 45 has no `mission-center` package |
| CI runs only `--syntax-check` and `ansible-lint` | Also runs the hardware-free tags twice in a container | Lint cannot catch a task that fails or never converges |
| Open the firewall for GSConnect | No task | The default `FedoraWorkstation` zone already allows ports 1714-1764 |
| "No window effects" dconf defaults | Left unset | The target laptop does not set them |
| Replace dconf list settings | Add missing entries only | A replace disabled extensions the user had enabled |
| Poll `modinfo` for the NVIDIA module | `akmods` for the newest installed kernel | After an upgrade the running kernel is not the one that will boot |
| `X-GNOME-Autostart-enabled=false` | `Hidden=true` | systemd's autostart generator ignores the former |
| `--check --diff` on a fresh VM | `--tags repos` first, then `--check --diff` | Check mode cannot see packages from repositories it has not added |
| Package lists in `vars/` | In `defaults/` | `vars/` outranks `host_vars`, so no machine could override a list |
| Home is `/home/{{ user }}` | Read from the account database | An account can live elsewhere |
| Install the RPM Fusion release packages unverified | Verify with keys from `distribution-gpg-keys` | Fedora ships the keys, so nothing needs to be trusted on first download |

## Out of scope

- Personal data, backups, SSH keys, tokens and app logins: the repo is public, so secrets never
  enter it.
- Automated Secure Boot MOK enrollment and fingerprint enrollment: both need a human at a
  screen or a password.
- Theming, icon packs, GRUB themes, custom wallpapers.
- Provisioning the VM itself (snapshots are manual), and dual-boot/Windows concerns.
- Uninstalling anything from a machine the playbook did not install.
