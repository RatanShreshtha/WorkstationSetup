# Workstation Setup

An Ansible playbook that turns a fresh Fedora Workstation install into a machine you can work on
every day. It enables RPM Fusion, Flathub, Terra and two COPRs, installs drivers, media codecs,
development tooling and applications, then configures GNOME and your shell.

It configures the machine it runs on, so there is no SSH setup.

> [!WARNING]
> The default [inventory](inventory) names the host `laptop`, which loads
> [host_vars/laptop.yml](host_vars/laptop.yml): NVIDIA drivers, the hostname `tesseract` and the
> author's git identity. **On any other machine, do not use the default inventory.** See
> [Running on another machine](#running-on-another-machine).

## Contents

- [Requirements](#requirements)
- [Quick start](#quick-start)
- [Running on another machine](#running-on-another-machine)
- [What it does](#what-it-does)
- [What it changes and what it keeps](#what-it-changes-and-what-it-keeps)
- [Settings](#settings)
- [Manual steps](#manual-steps)
- [Running part of the playbook](#running-part-of-the-playbook)
- [Troubleshooting](#troubleshooting)
- [Development](#development)

## Requirements

- Fedora Workstation, current release (45 at the time of writing)
- A user account with `sudo` rights
- A network connection
- Ansible and the tools the playbook calls:

```sh
sudo dnf install ansible git flatpak python3-psutil
```

The `ansible` package includes the `community.general` collection the playbook uses. `ansible-core`
alone does not.

## Quick start

For the target laptop:

```sh
git clone https://github.com/RatanShreshtha/WorkstationSetup.git
cd WorkstationSetup

# 1. Add the software repositories. This step changes the system.
ansible-playbook site.yml -K -e "user=$USER" --tags repos

# 2. Preview the rest.
ansible-playbook site.yml -K -e "user=$USER" --check --diff

# 3. Apply it.
ansible-playbook site.yml -K -e "user=$USER"
```

- `-K` asks for your sudo password.
- If `sudo` asks for a fingerprint, start the playbook as root instead, without `-K`:
  `sudo ansible-playbook site.yml -e "user=$USER"`. Ansible cannot answer a fingerprint prompt.
- `-e "user=..."` is required. It names the existing account whose shell, dotfiles and desktop
  settings are configured.
- [ansible.cfg](ansible.cfg) selects the inventory, so `-i inventory` is not needed.
- Step 1 comes first because a preview cannot find packages in repositories that are not there yet.

A full run downloads a lot and takes a while. Reboot afterwards so a new kernel, the NVIDIA
module and the login shell take effect.

## Running on another machine

Give the machine its own host name. No hardware flag is on for an unknown name, so no drivers are
installed and the hostname and git identity are left alone:

```sh
ansible-playbook -i 'vm,' -c local site.yml -K -e "user=$USER"
```

The trailing comma matters: it tells Ansible that `vm,` is a host list and not a file.

To keep settings for that machine, put its name in `inventory` and add `host_vars/<name>.yml`:

```ini
desktop ansible_connection=local
```

```yaml
# host_vars/desktop.yml
workstation_intel_gpu: true
workstation_git_name: "Your Name"
workstation_git_email: "you@example.com"
```

## What it does

The files in `tasks/` run in this order.

| File | Task tags | What it does |
| --- | --- | --- |
| `system` | `update`, `repos`, `codecs`, `firmware`, `hostname` | Upgrades all packages. Adds RPM Fusion (signature checked), the `ghostty` and `starship` COPRs, Terra and Flathub, and disables the Fedora Flatpak remote. Installs full FFmpeg and multimedia codecs. Optionally updates firmware. Sets the hostname. |
| `drivers` | `nvidia`, `vaapi`, `fingerprint`, `printer`, `power` | NVIDIA driver and CUDA, Intel VA-API, `fprintd`, HP printing and scanning, laptop power services. Each depends on a hardware flag. |
| `development` | `dev_deps`, `programming_lang`, `cli_tools`, `editors`, `pipx`, `corepack` | Build toolchain and 32-bit libraries, Node.js, Go, Rust, Elixir, Java 25, uv, ruff, ty, Lua and LuaRocks, command line tools, Neovim and terminals, Python tools through pipx, pnpm and yarn through corepack. |
| `apps` | `apps` | Applications from dnf, including Distrobox, OpenLogi, Ollama and Tailscale. Enables the last two as services. |
| `flatpaks` | `flatpaks` | Applications from Flathub. |
| `desktop` | `desktop_pkgs`, `dconf`, `autostart` | GNOME extensions, battery percentage, weekday in the clock, GNOME Software removed from search and autostart. |
| `shell` | `fonts`, `fish`, `starship`, `nvim`, `git` | Nerd Fonts, fish as login shell, fish and starship configuration, zoxide and fzf in fish, shortcuts from `ls`, `tree`, `cat`, `du`, `df` and `top` to newer tools, Neovim for `vi`, `vim` and `$EDITOR`, git abbreviations, `lg` for lazygit, LazyVim, git identity, delta as the git pager. |

The package lists are in [group_vars/all/defaults.yml](group_vars/all/defaults.yml).

An application comes from dnf when a repository has it, and from Flathub only when it has no RPM,
was already in use as a Flatpak, or was chosen as one. See
[the decision record](docs/adr/0001-rpm-first-packaging.md).

## What it changes and what it keeps

Running the playbook again is safe. It upgrades packages and fills in what is missing.

| Item | Behavior |
| --- | --- |
| Packages | Upgraded on every run. Skip with `--skip-tags update`. Nothing you installed is removed, except where full FFmpeg replaces Fedora's `ffmpeg-free`. |
| `conf.d/workstation-aliases.fish` | Replaced on every run. The shortcuts and git abbreviations work when you type, not in scripts; `command ls` runs the original. |
| `config.fish`, `starship.toml` | Written only when absent. Delete the file to get the repository's version again. |
| Neovim | LazyVim is installed only when `~/.config/nvim` does not exist. An interrupted install resumes on the next run. |
| GNOME extensions and search providers | The playbook's entries are added. Yours stay. |
| Battery percentage, weekday in clock | Set on every run. |
| `~/.gitconfig` | `user.name` and `user.email` are set when both are configured. `core.pager` and `interactive.diffFilter` are set to delta only when unset. |
| Login shell | Set to fish on every run. |
| GNOME Software autostart | `~/.config/autostart/org.gnome.Software.desktop` is written on every run. |
| `/usr/local/bin/starship` | Removed, because it would shadow the packaged `starship`. |

The playbook does not undo anything. Reverting a commit does not uninstall packages.

## Settings

[group_vars/all/settings.yml](group_vars/all/settings.yml) holds these settings, all off or empty. A `host_vars` file
overrides them for one machine.

| Variable | Effect |
| --- | --- |
| `workstation_nvidia` | NVIDIA driver and CUDA; builds the module for the newest installed kernel |
| `workstation_intel_gpu` | `intel-media-driver`, `libva` and tools |
| `workstation_fingerprint` | `fprintd` and `fprintd-pam` |
| `workstation_hp_printer` | `hplip` and `hplip-gui` |
| `workstation_laptop` | `thermald`, `intel-lpmd`, `irqbalance` |
| `workstation_firmware_update` | Applies pending firmware updates; never reboots by itself |
| `workstation_hostname` | Sets the hostname when not empty |
| `workstation_git_name`, `workstation_git_email` | Written to `~/.gitconfig` when both are set |

Package lists can be overridden the same way, for example `apps_packages` or `flatpaks_apps`. A
list you set replaces the default list. GNOME extensions are `desktop_extension_packages`, each
with a `package` and a `uuid`.

## Manual steps

These need a person at the screen.

**Secure Boot and NVIDIA.** With Secure Boot on, the module builds but does not load until you
enroll its signing key. Before running the playbook:

```sh
sudo dnf install akmods mokutil openssl
sudo kmodgenca -a
sudo mokutil --import /etc/pki/akmods/certs/public_key.der   # choose a one-time password
sudo reboot                                                  # then pick "Enroll MOK"
```

**Fingerprint.** After the run, use GNOME Settings → Users, or:

```sh
fprintd-enroll -f right-index-finger
```

**Printer.** For the HP Smart Tank, add it in GNOME Settings → Printers, or run `hp-setup`.

**Tailscale.** Sign in with `sudo tailscale up`.

**OpenLogi.** Start its agent for your user: `systemctl --user enable --now openlogi-agent.service`.

**Not packaged.** The playbook does not install these, because none comes from a repository it
trusts. Follow each project's instructions:

- [Anycubic Slicer Next](https://wiki.anycubic.com/en/software-and-app/anycubic-slicer-next-linux)
  (official builds target Ubuntu 24.04, so use Distrobox)
- [KX-Bridge](https://gitea.it-drui.de/viewit/KX-Bridge-Release)
- [zgrok](https://zgrok.io/docs/installation)
- [Gogh](https://github.com/Gogh-Co/Gogh), for terminal colour themes

**Firmware.** Updates are opt-in because some need a reboot:

```sh
ansible-playbook site.yml -K -e "user=$USER" --tags firmware -e workstation_firmware_update=true
```

## Running part of the playbook

Each file in `tasks/` has a tag, and tasks have finer tags:

```sh
ansible-playbook site.yml --list-tags

# Drivers and codecs only
ansible-playbook site.yml -K -e "user=$USER" --tags drivers,codecs

# Everything except Flatpaks
ansible-playbook site.yml -K -e "user=$USER" --skip-tags flatpaks
```

`codecs`, `nvidia`, `vaapi`, `editors`, `fonts`, `apps`, `fish`, `starship` and `flatpaks` need the repositories.
On a machine that has never run the playbook, add `repos` to the tags.

## Troubleshooting

| Symptom | Cause and fix |
| --- | --- |
| `No package ... available` under `--check` | The repositories are not added yet. Run `--tags repos` first. |
| `Failed to download` or `Could not resolve host` | Network or mirror failure. Run again; finished tasks are skipped. |
| `Failed to import the required Python library (psutil)` | Install `python3-psutil`. |
| `Timed out waiting for become success or become password prompt` | `sudo` is waiting for a fingerprint. Run `sudo ansible-playbook ...` without `-K`. |
| Run stops at `Require the account to exist` | `user` does not name an account on this machine. |
| NVIDIA module built but not loaded | Secure Boot is on and the key is not enrolled. See [Manual steps](#manual-steps). |

## Development

```sh
ansible-playbook site.yml --syntax-check
ansible-lint
```

[lint.yml](.github/workflows/lint.yml) runs both. [run.yml](.github/workflows/run.yml) runs in a
Fedora 45 container: it previews the playbook (without the NVIDIA, firmware and hostname tasks),
runs everything but `update`, `apps` and `flatpaks` twice, fails if the second run changes
anything, previews each tag on its own, and checks that every package and Flathub ID exists. Both run on pull requests and on pushes to `master`. CI does
not cover real hardware, a live GNOME session or installing the application lists.

To test everything except hardware, use a Fedora Workstation VM as
[another machine](#running-on-another-machine): preview, run, then run again. With `--skip-tags
update`, the second run should report `changed=0`.

```text
site.yml        one play per task file, in dependency order
ansible.cfg     selects the inventory
inventory       the target laptop
group_vars/     settings for every machine
host_vars/      settings for one machine
tasks/          system, drivers, development, apps, flatpaks, desktop, shell
files/          dotfiles copied to your account
docs/adr/       decisions and their trade-offs
GLOSSARY.md     the words this repository uses
```

See [CONTRIBUTING.md](CONTRIBUTING.md) before sending a change.

## Known limitations

- The dotfiles come from the target laptop, so they carry its terminal setup.
- The `ghostty` configuration is not managed. [Gogh](https://github.com/Gogh-Co/Gogh) generates it
  and it points at a theme directory.
- Favourite apps and colour scheme are left unset.

## Author

**Ratan Kulshreshtha**: [RatanShreshtha](https://github.com/RatanShreshtha)

## License

MIT. See [LICENSE](LICENSE).
