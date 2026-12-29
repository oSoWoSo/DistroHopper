<p align="center">
  <img src="https://dh.osowoso.org/hop220.png" alt="DistroHopper" width="220" />
</p>

<h1 align="center">DistroHopper</h1>

<p align="center"><strong>Download, create and run virtual machines of many operating systems.</strong></p>

<p align="center">
  Built on upstream <a href="https://github.com/quickemu-project/quickemu">Quickemu</a>,
  with a template-per-distro downloader (<code>qget</code>), generated offline
  metadata, and optional GUI and terminal front-ends.
</p>

<p align="center">
  <a href="https://github.com/oSoWoSo/DistroHopper/releases">⬇️ Releases</a>
  &nbsp;·&nbsp;
  <a href="https://dh.osowoso.org/">🌐 Website</a>
  &nbsp;·&nbsp;
  <a href="https://github.com/oSoWoSo/DistroHopper">🐙 GitHub</a>
</p>

---

## What is DistroHopper?

DistroHopper is a set of Bash tools built on
[Quickemu](https://github.com/quickemu-project/quickemu). Once installed, the
core workflow is two commands:

```shell
qget ubuntu 22.04            # download the image and write ubuntu-22.04.conf
quickemu --vm ubuntu-22.04.conf
```

`qget` handles the download and the VM configuration; `quickemu`, the upstream
VM engine, runs the VM. Around those two, DistroHopper adds:

- separate distro templates (`templates/<os>`) and a generated static copy
  (`public/<os>`) that `qget` reads;
- `generate`, which rebuilds `public/` from `templates/`;
- optional front-ends: `dh` (yad GUI), `q`, `qrun`, `quicktui` (gum TUIs) and
  `quickfzf` (fzf TUI);
- `dh-refresh`, for unattended metadata refreshes (optionally daily via cron).

The repository currently ships generated metadata for **101 systems** in
`public/`. Having metadata is not a guarantee that every image downloads or
boots; see [`docs/release-audit.md`](docs/release-audit.md) for the current
audit and known failures.

## Why DistroHopper?

DistroHopper started because getting changes into upstream Quickemu was hard.
This repository keeps those changes in one place and adds tooling around the
same Quickemu engine.

| Aspect | DistroHopper | Upstream Quickemu |
|--------|--------------|-------------------|
| Distro data | One file per distro in `templates/<os>`, plus a generated `public/<os>` copy. | Inside the single `quickget` script. |
| Adding or fixing a distro | Edit one template file, then regenerate. | Patch the large `quickget` script. |
| Metadata | `qget` reads `public/` by default; `--templates` reads live data. | `quickget` queries the mirrors live. |
| Changes ahead of upstream | Local patches live here first — for example, the 32-bit x86 guest mapping is open upstream as PR #1982. | Land after upstream review. |
| Tooling | `qget`, `generate`, `dh`, `q`, `qrun`, `quicktui`, `quickfzf`, `dh-refresh`. | `quickemu`, `quickget`. |

Use DistroHopper if you want the template split, offline metadata, the extra
front-ends, or the local patches. Use plain Quickemu/quickget if you only want
the upstream engine and downloader.

## Project status

DistroHopper is still a testing project — the man page calls it a "Still
Testing version". This is the state of each part in the source tree:

| Part | Version | State | Architecture |
|------|---------|-------|--------------|
| `qget` | 0.9 | **Beta.** Downloads an image and writes a VM config. | `--arch`; defaults to the host architecture. |
| `generate` | 0.6 | **Beta.** Rebuilds `public/` from `templates/`. | Records each distro's `QEMU_ARCH` list. |
| `quickemu` | upstream 4.9.10 + local patches | Runs the VMs. Not plain upstream — see below. | Runs the guest architecture from the `.conf`. |
| `dh` (yad GUI) | 0.93 | **In development.** | Architecture/Release/Edition picker in the supported-VM launchers; calls `qget --arch`. |
| `q` | 0.70 | **In development.** | Architecture picker; host architecture is the default. Prefers `qget`, falls back to `quickget`. |
| `qrun` | 0.3 | **In development.** | Architecture picker when `qget` is the downloader; with `quickget` only, it uses the host architecture. |
| `quicktui` | 0.34 | **In development** (usable, under heavy development). | Architecture picker; uses `qget`. |
| `quickfzf` | 0.4 | **In development.** | Architecture picker when `qget` is the downloader; with `quickget` only, it uses the host architecture. |

The terminal front-ends ask for the guest architecture before release and
edition when the distro declares more than one; `dh` uses a combined
Architecture/Release/Edition form in its supported-VM launchers. The selection
is passed to the downloader as `--arch`. The release audit still notes that
multi-architecture downloads and boots are not certified, so the command-line
tools remain the most complete path.

### Quickemu patches

The `quickemu` in this repository is **upstream Quickemu 4.9.10 plus local
patches**, not an unmodified copy. The local changes include:

- snapshot handling that returns errors instead of exiting, and refuses
  snapshot changes while the VM is running;
- EFI NVRAM variable paths (`edk2-i386-vars.fd`);
- deferred QEMU lookup, and mapping 32-bit x86 guests (`i586`, `i686`, `x86`)
  to QEMU's `i386` binary.

The 32-bit mapping is not upstream yet; the PR is open:
[quickemu#1982](https://github.com/quickemu-project/quickemu/pull/1982).
Upstream PR and issue status is tracked in
[`docs/upstream-quickemu.md`](docs/upstream-quickemu.md).

## The tools

Start with `qget` + `quickemu`. The other tools are optional helpers or
front-ends.

### Core

| Tool | Type | What it does |
|------|------|--------------|
| [`qget`](https://github.com/oSoWoSo/DistroHopper/blob/all/qget) | CLI | Download an OS image and create its VM config (`.conf`). |
| [`generate`](https://github.com/oSoWoSo/DistroHopper/blob/all/generate) | CLI | Build `public/` metadata from `templates/`. |
| [`quickemu`](https://github.com/quickemu-project/quickemu) | CLI | Run a VM from a `.conf` file. |

### `qget` vs `quickget`

The difference is the template split. `qget` reads each distro from
`templates/<os>` (or its generated `public/<os>` copy); `quickget` keeps every
distro inside its own script (`releases_*()`, `editions_*()`, `arch_*()`
functions).

`quickget` is included in this repository only for comparison and to make it
easier to apply changes to our tooling. Use `qget`; `quickget` is only a
fallback in some terminal front-ends when `qget` is not installed.

### Other quickget builds

- [quickget-](https://github.com/oSoWoSo/DistroHopper/tree/open-source-only/quickget) — open source version without the proprietary OSes (Mac, Windows).
- [quickget+](https://github.com/oSoWoSo/DistroHopper/tree/quickget-extended/quickget) — extended version with more distros than upstream Quickemu.
- [quickget+gum](https://github.com/oSoWoSo/DistroHopper/tree/quickget-gum-UI/quickget) — quickget+ with a gum UI.
- [quickget+ebg](https://github.com/oSoWoSo/DistroHopper/tree/quickget-ebg-UI/quickget) — quickget+ with an easybashgui UI.

### I made some user interfaces for Quickemu

🦚 [dh](https://github.com/oSoWoSo/DistroHopper/blob/all/dh) — GUI using yad

🕊️ [quickfzf](https://github.com/oSoWoSo/DistroHopper/blob/all/quickfzf) — TUI using fzf

🐲 [quicktui](https://github.com/oSoWoSo/DistroHopper/blob/all/quicktui) — TUI using gum (🚧 usable but under heavy development)

🐅 [qrun](https://github.com/oSoWoSo/DistroHopper/blob/all/qrun) — TUI using gum (offline launch and snapshot management)

🦈 [q](https://github.com/oSoWoSo/DistroHopper/blob/all/q) — TUI using gum

Architecture support differs per front-end; the table in **Project status**
lists what each one actually does.

[![asciicast](https://asciinema.org/a/fPcYGWhF8aGoJJ5M30Q1CWdqe.svg)](https://asciinema.org/a/fPcYGWhF8aGoJJ5M30Q1CWdqe)

## Installation

### From a source checkout (primary)

```shell
git clone https://github.com/oSoWoSo/DistroHopper.git
cd DistroHopper
./dh
```

On the first run, `dh` installs the required packages with `apt`, `dnf`,
`pacman` or `xbps-install`, copies the tools into `/usr/bin`, and then opens the
GUI. The GUI is still in development; the installed command-line tools
(`qget`, `generate`, `quickemu`) are the most complete part.

The scripts can also be run in place (`./qget`, `./quickemu`) once the
requirements are installed.

### AppImage (x86_64 only)

The AppImage workflow builds for **x86_64 only** and bundles only
`qemu-system-x86_64`. It is a convenience build, not the primary way to run
DistroHopper.

1. Download the latest `DistroHopper-*.AppImage` from
   [Releases](https://github.com/oSoWoSo/DistroHopper/releases).
2. Make it executable and run it:

   ```shell
   chmod +x DistroHopper-*.AppImage
   ./DistroHopper-*.AppImage
   ```

### Requirements

- A Linux host.
- QEMU (`qemu-system-*`, `qemu-img`).
- `bash`, `coreutils`, `grep`, `sed`, `util-linux`, `procps`, `python3`, `jq`,
  `curl`, `wget`, `unzip`, `zsync`, `socat`, `swtpm`, `genisoimage`/`cdrtools`,
  `xdg-user-dirs`, `xrandr`.
- A SPICE viewer (`spice-gtk` / `virt-viewer`) if you use the graphical display.
- Front-end extras: `yad` (`dh`), `fzf` (`quickfzf`), `gum` (`q`, `qrun`,
  `quicktui`).

The exact package names per distro are in the `install_needed_*` functions in
[`dh`](https://github.com/oSoWoSo/DistroHopper/blob/all/dh).

## Quick start

### Download and run a VM

```shell
qget ubuntu 22.04            # writes ubuntu-22.04.conf
quickemu --vm ubuntu-22.04.conf
```

With an edition:

```shell
qget nixos unstable minimal  # writes nixos-unstable-minimal.conf
```

Choose a guest architecture explicitly:

```shell
qget --arch arm64 fedora-linux 43 Workstation
```

`qget` uses the host architecture by default. Use `qget --show <os>` to inspect
what is available, and `qget --list` to list supported systems.

If you are running from the checkout without installing, use `./qget` and
`./quickemu` instead.

### Refresh the distro metadata

```shell
./generate --all       # every distro, in order
./generate --parallel  # every distro, in parallel
./generate <os>        # just one distro
./generate --test <os> # check the image URLs for one distro
./generate --test -p   # check every distro and rebuild TODO/all
```

`TODO/all` is an aligned snapshot of the URL checks, sorted alphabetically by OS.
A single-distro check updates that distro's results and keeps the other cached
results. Checks for different OSes can run concurrently; updates for the same
OS and publication of the report are serialized with `flock` (util-linux).
`SKIP` means there was no URL to check or no check results are available yet.
Running without `--test` refreshes metadata without changing the report.

Or unattended:

```shell
dh-refresh                # refresh every distro now
dh-refresh alpine debian  # refresh only these
dh-refresh --install-cron # daily refresh at 04:00 (opt-in)
```

The cron schedule is opt-in; the other entries in your crontab are left alone.

## Metadata: static vs live

`templates/<os>` is the dynamic source: its `releases_()`, `editions_()` and
`arch_()` functions query the upstream mirrors, which needs network access.
`public/<os>` is the static copy generated from the templates, so listing
systems, releases and editions works offline; only the download needs the
network. A distro whose upstream cannot be reached keeps its previous metadata,
so a failed run never removes a distro from the list.

To use the live templates instead of `public/`:

```shell
qget --templates --show <os>
qget --templates --list
```

The GUI exposes the same switch under *Options → Metadata source*.

<details>
<summary>What does “Renew supported” refresh?</summary>

* **Options → Renew supported** rebuilds the supported `.desktop` launchers
  and their embedded architecture/release/edition choices from the selected
  metadata source and refreshes the ready-VM launchers from
  the `.conf` files in your VM directory. It does **not** run `generate`,
  download ISO images, or upgrade existing VMs.
* With the default **public/** source, the available releases are only as new
  as the last metadata generation. Run `./dh-refresh` (or `./generate --parallel`)
  first, then click **Renew supported** to show newly discovered releases.
* With the **templates/** source, renewal queries upstream live. It still
  does not download installation images; those are downloaded by `qget` when
  you select a supported system and confirm a release/edition.
* Metadata generation discovers releases and image URLs; it is not an ISO
  download/update operation.

Desktop regeneration uses four distro workers by default, refilling each slot
as soon as any worker finishes (without waiting for an older slow worker). Set
`DH_RENEW_JOBS=8 ./dh` to change the limit, or `DH_RENEW_JOBS=1 ./dh` for serial
regeneration. Opening a supported system always shows a confirmation form.
Single available values appear read-only; multiple values use dropdowns.
The Edition field is omitted when there are no editions. For example, AgarimOS
shows its fixed architecture/release read-only and an edition dropdown. Even
when every value is fixed, Cancel/OK is required before downloading. All values
remain embedded in the entry, which works from YAD or directly as a `.desktop` file.

Supported entries contain the inline YAD command and all architecture, release
and edition values directly in `.desktop`. The selection calls normal
`qget --arch <arch> <distro> <release> [edition]`. There is no picker script,
custom qget mode, DistroHopper helper or external choice cache. Ready entries
use `Exec=quickemu --vm ...` with the absolute VM config path. Neither entry
type needs DistroHopper running. `qget` and YAD (supported entries) or `quickemu`
(ready entries) must be installed. Invalid combinations are rejected before
starting a download.

A top-right percentage bar shows the completed/total distro
count, updating as parallel workers finish, followed by the ready-VM refresh.
The ready refresh counts as one final work unit, so the bar reaches 100% only
after it finishes. Failed workers count as processed; failures are reported
separately rather than silently treated as successful regeneration.
Regeneration status is shown in the progress window only; no desktop
notifications or notification service are needed.

</details>

## Documentation

- [Website](https://dh.osowoso.org/)
- [Quickemu wiki](https://github.com/quickemu-project/quickemu/wiki) — the
  underlying VM engine.
- [Man page](documents/distrohopper.1.md)
- [Release audit](docs/release-audit.md)
- [Upstream Quickemu tracker](docs/upstream-quickemu.md)

## Thanks to

- [easybashgui](https://github.com/BashGui/easybashgui)
- [yad](https://github.com/v1cont/yad)
- [fzf](https://github.com/junegunn/fzf)
- [gum](https://github.com/charmbracelet/gum)
- [quickemu](https://github.com/quickemu-project/quickemu)
- Special thanks to all members of **LINUX** community.

Enjoy...

## License

DistroHopper is released under the
[GNU General Public License v3](LICENSE).

![Alt](https://repobeats.axiom.co/api/embed/a2ddede7bf2c42e7c6cc92602c461ea8c86fd9f2.svg "Repobeats analytics image")