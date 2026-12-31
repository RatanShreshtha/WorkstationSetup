# Contributing

Open an issue before a large change. Small fixes can go straight to a pull request.

## Pull requests

1. Fork the repository and branch from `master`.
2. Make the change and run the checks below.
3. Open a pull request against `master`. CI must pass.

## Checks

```sh
ansible-playbook site.yml --syntax-check
ansible-lint
```

[.ansible-lint](.ansible-lint) holds the playbook to the `production` profile. CI also runs a
subset of the playbook twice in a container; see [run.yml](.github/workflows/run.yml).

## Conventions

- Use fully qualified module names (`ansible.builtin.dnf`).
- A task must report `changed` only when it changed something. A second run must be clean.
- Do not overwrite files or lists the user edits.
- Each task tag must work on its own, apart from needing the `repos` tag first.
- Put package lists in `roles/<role>/defaults/main.yml`, named `<role>_..._packages`. CI finds
  dnf names by that suffix.
- Gate hardware tasks behind a `workstation_*` flag that defaults to off.
- Install from dnf when possible; see [the decision record](docs/adr/0001-rpm-first-packaging.md).
- Update the [README](README.md) when behavior changes.

## Secrets

The repository is public. Never commit tokens, keys or passwords.
