# Glossary

**Workstation**: a machine this playbook configures. It is always the machine the playbook runs
on, never a remote one.

**Hardware flag**: a boolean that is false in `group_vars/all.yml` and that a `host_vars` file
turns on for one machine. Flags let the same playbook run on a VM and on the laptop.

**Target laptop**: the Dell Inspiron 16 Plus 7630 described by `host_vars/laptop.yml`.

**RPM-first**: a package comes from dnf whenever an enabled repository has it, and from Flathub
only when no RPM exists or the application was already used as a Flatpak. No application is
installed twice.

**Keep/drop table**: the table in the spec that records, for each candidate application, whether
the playbook keeps it and what replaces a dropped one.
