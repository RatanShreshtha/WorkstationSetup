# Workstation Setup

An Ansible playbook that turns a fresh Fedora Workstation install into a machine you can work on
every day. It enables RPM Fusion, Flathub and the COPRs the tools need, installs drivers, media
codecs, development tooling and applications, then configures GNOME and your shell.

It runs against `localhost` (see [inventory](inventory)), so there is no SSH setup: you run it on
the machine you want to configure. It is built for one target laptop, and every hardware step is
gated by a flag in that machine's `host_vars` file. Another machine, such as a test VM, has its own
host entry and inherits none of those flags, so the hardware plays do nothing there.

The design decisions behind the layout are in
[docs/adr/0001-rpm-first-packaging.md](docs/adr/0001-rpm-first-packaging.md), and the vocabulary in
[GLOSSARY.md](GLOSSARY.md).

## Requirements

- Fedora Workstation, current release (45 at the time of writing)
- A user account with `sudo` rights
- Ansible, git and flatpak:

```sh
sudo dnf install ansible git flatpak python3-psutil
```

## Quick start

```sh
git clone https://github.com/RatanShreshtha/WorkstationSetup.git
cd WorkstationSetup
ansible-playbook -i inventory site.yml -K -v -e "user=$USER"
```

- `-K` asks for your sudo password. Every play runs with `become: true`.
- `-e "user=..."` is **required**. It is the account whose shell, dotfiles and desktop settings
  are configured, so run the playbook as that same user.

A full run downloads a lot of packages and takes a while. To see what would change first, add
the repositories and then do a dry run. Without that first step `--check` fails on a fresh
machine, because a dry run cannot find packages from repositories that are not there yet.

```sh
ansible-playbook -i inventory site.yml -K -e "user=$USER" --tags repos
ansible-playbook -i inventory site.yml -K -e "user=$USER" --check --diff
```

## Hardware flags

`group_vars/all.yml` turns every hardware flag off, so a VM or an unknown machine installs no
drivers. [host_vars/laptop.yml](host_vars/laptop.yml) turns on what the target laptop
has:

| Flag | Effect |
| --- | --- |
| `workstation_nvidia` | `akmod-nvidia`, CUDA, power management, and builds the kernel module for the newest installed kernel |
| `workstation_intel_gpu` | VA-API acceleration: `intel-media-driver`, `libva` |
| `workstation_fingerprint` | `fprintd` and PAM integration |
| `workstation_laptop` | `thermald`, `intel-lpmd`, `irqbalance` |
| `workstation_firmware_update` | Runs `fwupdmgr update`, off by default because it may need a reboot |
| `workstation_hostname` | Sets the hostname when non-empty |
| `workstation_git_name`, `workstation_git_email` | Written to `~/.gitconfig` when set |

Two steps stay manual because both need a human at the screen:

- **Secure Boot and the NVIDIA module.** With Secure Boot on, enroll the akmods key first:
  `sudo kmodgenca -a`, `sudo mokutil --import /etc/pki/akmods/certs/public_key.der`, reboot, and
  complete the MOK enrollment screen. Only then install the drivers.
- **Fingerprint enrollment.** After the run, enroll a finger with
  `fprintd-enroll -f right-index-finger` and confirm it in GNOME Settings → Users.

Firmware updates are opt-in:

```sh
ansible-playbook -i inventory site.yml -K -e "user=$USER" --tags firmware -e workstation_firmware_update=true
```

## Running only part of the playbook

Each role is a play with its own tag, and tasks carry finer-grained tags. The current tag list comes
from Ansible itself, so it never goes stale:

```sh
ansible-playbook -i inventory site.yml --list-tags -e "user=$USER"
```

```sh
# Drivers and codecs only
ansible-playbook -i inventory site.yml -K -e "user=$USER" --tags "drivers,codecs"

# Everything except the Flatpak application set
ansible-playbook -i inventory site.yml -K -e "user=$USER" --skip-tags "flatpaks"
```

## What the roles do

| Role / play tag | Task tags | What it does |
| --- | --- | --- |
| `system` | `update`, `repos`, `codecs`, `firmware`, `hostname` | Upgrades all dnf packages; installs the RPM Fusion release packages and appstream data, the `ghostty` and `starship` COPRs, and Flathub (disabling the Fedora Flatpak remote); swaps in full FFmpeg, adds the multimedia groups and OpenH264; optionally runs firmware updates; sets the hostname. |
| `drivers` | `nvidia`, `vaapi`, `fingerprint`, `power` | NVIDIA driver plus CUDA and power packages (builds the kernel module), Intel VA-API, `fprintd`, and laptop power services. Each is gated by a hardware flag. |
| `development` | `dev_deps`, `programming_lang`, `cli_tools`, `editors`, `pipx`, `corepack` | 32-bit compat libraries, the development package groups, Node.js, Go, Rust, Elixir, Java 25, the command line tools (`bat`, `eza`, `ripgrep`, `fzf`, `lazygit`, `gh`, …), terminals and Neovim, pipx-managed Python tools, and corepack for pnpm/yarn. |
| `apps` | `apps` | Desktop applications packaged for Fedora (`mediawriter`, `papers`, `ptyxis`, LibreOffice, `7zip`, `yt-dlp`, hunspell dictionaries, …). |
| `flatpaks` | `flatpaks` | GUI applications with no Fedora package, or already used as Flatpaks (VS Code, Zed, GIMP, Inkscape, Blender, FreeCAD, VLC, Signal, Bitwarden, …). |
| `desktop` | `desktop_pkgs`, `dconf`, `autostart` | GNOME extensions from RPM, a curated dconf set (enabled extensions, battery percentage, weekday clock, no GNOME Software search results), with the extensions and search settings you added yourself left in place, and GNOME Software kept out of autostart. |
| `shell` | `fish`, `starship`, `nvim`, `git` | fish as the login shell, `config.fish`, `starship.toml`, LazyVim with pinned plugins from `lazy-lock.json`, and `~/.gitconfig`. |

Packaging rule: an application comes from dnf when a repository has it, and from Flathub only
otherwise. No application is installed from both.

## Verifying a change

```sh
ansible-playbook -i inventory site.yml --syntax-check
ansible-lint
```

Both run in CI on every push and pull request ([.github/workflows/lint.yml](.github/workflows/lint.yml)).

CI also runs the parts that need no hardware, GNOME session or systemd twice in a Fedora 45
container, and fails if the second run changes anything
([.github/workflows/run.yml](.github/workflows/run.yml)).

For a real test, add the VM as its own host in `inventory`, run `--check --diff`, then the real
run, then a second run that must report `changed=0`. The VM has no `host_vars` entry, so every
hardware flag is off. Then run it on the laptop and confirm a second run also reports `changed=0`.

## Repository layout

```text
site.yml                        # one play per role, in dependency order
inventory                       # localhost
group_vars/all.yml              # hardware flags, default off
host_vars/laptop.yml       # the target laptop's flags and identity
roles/
  system/                       # update, repositories, codecs, firmware, hostname
  drivers/                      # nvidia, va-api, fingerprint, power
  development/                  # toolchain, languages, CLI tools, pipx, corepack
  apps/                         # RPM desktop applications
  flatpaks/                     # Flathub applications
  desktop/                      # GNOME packages, dconf, autostart
  shell/                        # fish, starship, nvim, git
docs/adr/                       # decisions with trade-offs
```

To add software, add it to the `vars/main.yml` list of the right role: `apps_packages` for an RPM,
`flatpaks_apps` for a Flatpak, `development_cli_tools` for a command line tool.

## Known limitations

- **The dotfiles reflect one machine.** `config.fish`, `starship.toml` and `lazy-lock.json` are
  copied from the target laptop, so they carry its terminal setup rather than a generic default.
- **Dotfiles are installed once.** An existing `config.fish`, `starship.toml` or Neovim config is
  never overwritten. To take the repository's version again, delete the file and re-run.
- **The `ghostty` config is not managed.** It is generated by [Gogh](https://github.com/Gogh-Co/Gogh)
  and references a theme directory, so the role installs the package and leaves the file alone.
- **Flatpak installs need network access to Flathub** and take a while on a fresh machine; the
  `flatpaks` tag is the one to skip when you only want drivers and tooling.
- **Some dconf keys are deliberately unset.** Favourite apps and colour scheme differ per user, so
  the playbook does not guess them.
- **Secure Boot and fingerprint enrollment are manual.** See the section above.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The repo follows
[Ansible best practices](https://docs.ansible.com/ansible/latest/playbook_guide/playbooks_best_practices.html).

## Author

**Ratan Kulshreshtha**: [RatanShreshtha](https://github.com/RatanShreshtha)

## License

MIT. See [LICENSE](LICENSE).
