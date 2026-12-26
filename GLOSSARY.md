---
# A "workstation" is any machine this playbook configures: the local host in
# `inventory`, never a remote machine. The inventory host `laptop` is one
# workstation; a test VM added to the inventory is another.

# A "hardware flag" is a boolean in `group_vars/all.yml` (default false) that a
# host overrides in its `host_vars` file to switch on hardware-specific tasks.
# Flags exist so the same playbook runs cleanly on a VM and on the laptop.

# The "target laptop" is the Dell Inspiron 16 Plus 7630 described by
# `host_vars/laptop.yml`, the machine all hardware flags are on for. It is the
# only workstation with a host_vars file.

# "RPM-first" means a package is installed from dnf whenever an enabled
# repository has it, and from Flathub only when no RPM exists or the app is
# already used as a Flatpak. No application is installed twice.

# A "keep/drop table" is the review surface in the spec that lists, for every
# application the playbook could install, whether the playbook keeps it and
# which replacement covers a dropped entry.
