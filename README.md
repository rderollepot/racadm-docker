# racadm-docker

Dell's `racadm` CLI, packaged as a container image plus a thin wrapper, so it
can be used on machines Dell does not ship it for — macOS in particular, and
any arm64 host.

Dell distributes `srvadmin-idrac` only as x86_64 RPMs for RHEL-family Linux.
This repo builds a CentOS Stream 9 image with the Dell System Update repo
enabled, installs `racadm` into it, and provides a `racadm` command that runs
that image with the right platform and mounts transparently.

## Install

```sh
make build      # builds racadm:latest (slow: pulls the Dell repo, ~10 min)
make install    # symlinks bin/racadm into ~/.local/bin
```

`make install` uses `PREFIX=$HOME/.local` by default; override it if you keep
user binaries elsewhere:

```sh
make install PREFIX=/usr/local
```

Then `racadm` works like the native binary:

```sh
racadm -r 192.0.2.10 -u admin -p secret getsysinfo
```

`make check` confirms the image is present and answers.

## How the wrapper behaves

The **current directory is mounted at `/mnt`** and is also the container's
working directory, so file arguments resolve either way:

```sh
racadm -r 192.0.2.10 -u admin -i sslkeyupload -t 1 -f server.key
racadm -r 192.0.2.10 -u admin -i sslkeyupload -t 1 -f /mnt/server.key
```

A TTY is only allocated when stdin *is* one, so piping works — which matters
for the credential workaround below:

```sh
printf '%s\n%s\n' "$user" "$pass" | racadm -r 192.0.2.10 -i getsysinfo
```

### Environment overrides

| Variable | Default | Purpose |
|---|---|---|
| `RACADM_IMAGE` | `racadm:latest` | Image to run |
| `RACADM_PLATFORM` | `linux/amd64` | Container platform |
| `RACADM_MOUNT` | current directory | Host directory bound to `/mnt` |
| `RACADM_DOCKER` | `docker` | Container CLI (e.g. `podman`) |

`RACADM_MOUNT` is the one to reach for when a script needs to expose a
directory other than its own working directory:

```sh
RACADM_MOUNT="$PWD/certs" racadm -r 192.0.2.10 -u admin -i \
  sslcertupload -t 1 -f /mnt/server.crt
```

## Notes from the field

Two non-obvious things are baked in, both learned the hard way:

**SHA-1 signatures.** RHEL 9 distrusts SHA-1 package signatures by default,
which breaks the Dell repo. The image runs
`update-crypto-policies --set DEFAULT:SHA1` before bootstrapping it. See
Red Hat's [note on SHA-1 in RHEL 9](https://www.redhat.com/en/blog/rhel-security-sha-1-package-signatures-distrusted-rhel-9).

**Passwords via `-p`.** iDRAC9 firmware 7.x rejects some special characters
passed with `-p PASSWORD`, failing with *"Unable to perform requested
operation"*. Use `-i` instead — racadm then reads username and password from
stdin, which the wrapper supports by never forcing a TTY. See the
[Dell community thread](https://www.dell.com/community/en/conversations/systems-management-general/unable-to-upload-private-ssl-key/66c47fd85637db1fca1acc80).

## Scope

This repo is deliberately just the tool. Certificate authorities, key
material, server inventories, and renewal workflows belong in the projects
that consume it.
