# TMS Smart Setup

Docs: https://doc.tmssoftware.com/smartsetup/guide/creating-bundles.html. Schema:
`https://raw.githubusercontent.com/tmssoftware/smartsetup/refs/heads/main/tms/example-config/tmsbuild.schema.json`
(put it in a `# yaml-language-server: $schema=` comment for editor checks; it follows
the main branch, not 3.5: see below).

## `tmsbuild.yaml` (repository root)

```yaml
minimum required tmsbuild version: 3.5

application:
  id: acme.widgets                # = version.txt's prefix
  name: Widgets                   # the "<name> <version> -> OK." line of tms output
  description: ...
  company name: <vendor.name>
  copyright: <vendor.copyright>
  license: <license.id>
  # No "homepage": 3.5 rejects it. No "url": the registry script adds it.
  version file: version.txt

supported frameworks:
  vcl:                            # the design package (IDE)
    ide since: delphi13           # the oldest release: delphisydney for 10.4
    platforms:
      - win32intel
      - win64intel
  rtl:                            # the runtime package
    ide since: delphi13
    platforms:                    # + macos64intel, macos64arm, linux64
      - win32intel
      - win64intel

packages:
  - WidgetsRT: [runtime, rtl]
  - WidgetsDT: [design, vcl]

package options:
  root package folder: Package
  package folders:                # one line per release; "delphi13+" fails in 3.5
    delphi13: 370
```

- `ide since` per framework, the oldest supported release; the design package's
  framework is `vcl` (or `fmx`) even when the runtime one is `rtl`.
- Leave a platform out of `rtl` when the `.dpk` needs an `{$IFDEF}` in its clauses
  for it (Smart Setup rewrites them without directives); say so in a comment, list
  it in `TmsExcludedPlatforms` of `Product.psd1`, and point those users to the IDE
  or DPM.
- The convention check verifies the id (= `version.txt`), `version file`, the
  license, the package list, the platforms and `ide since` of each framework, and
  the folder of each release; it refuses `homepage` and `delphiNN+`.

## Validation: `Build-TMSBundle.ps1 -TmsExe <tms.exe>`

1. Convention check.
2. `Copy-PublishableFiles` into `Output\TMS\Bundle\<product id>`.
3. A private `tms.config.yaml` at `Output\TMS\Bundle`: `error if skipped: true`
   (a skipped IDE or platform fails instead of passing silently), the `tms` and
   `community` servers disabled, `skip register: true`, the one Delphi version and
   its platforms.
4. `tms build -full -config:<that file>` from that root; success marker
   `<name> <version> -> OK.`.
5. Output check: every package, `.dcp` and sample `.dcu` in
   `Package\<folder>\<platform>\Release` and `\Debug`; no
   `.tmssetup\build\bpl` folder (it would mean a registration happened).

Smart Setup scans every folder under its root: never nest the bundle root and the
registry root (`Output\TMS\Bundle` and `Output\TMS\Registry` stay siblings).

## Private registry: `Build-TMSRegistry.ps1`

- Writes `Output\TMS\Registry\<registry>-registry.zip` holding
  `<product id>/tmsbuild.yaml`, the definition with `url: <git url>` and
  `vcs protocol: git` added after `version file:`. The url defaults to the
  `origin` remote; `-RepositoryUrl` sets another. A local path is written with
  forward slashes (`X:/Repositories/<id>.git`). The registry name defaults to
  `RegistryName` of `Product.psd1` (the profile's `tms.registryName`).
- With `-TmsExe`, installs from that zip into a private root
  (`Output\TMS\Registry\Install`, only this registry enabled, no registration) and
  checks that the installed commit is the remote's default branch head
  (`git ls-remote <url> HEAD`): it validates the **pushed** state.
- `-PublishDirectory <folder>` merges the product into the `<registry>-registry.zip`
  of that folder (`Set-TmsRegistryEntry`): it replaces the entries under `<id>/`
  (or `<id>\`), keeps every other product, creates the zip when missing, and
  rewrites it through a temporary copy. Consumers run
  `tms server-add <registry> zipfile file:///<path>/<registry>-registry.zip`, then
  `tms install <product id>`.
- To list, add or remove products of a shared registry by hand (or to merge from a
  project whose registry script copies its zip instead of merging):
  `scripts/merge-tms-registry.ps1 -RegistryZip <shared zip> -Definition
  Output\TMS\Registry\staging\<id>\tmsbuild.yaml`.

## Publishing updates

- The registry carries no version: pushing to the remote its entry points at
  publishes; the entry changes only with the definition's `application` section.
  Consumers get the new version with `tms update`.
- A product without a network remote can get a bare repository in the profile's
  `tms.bareRepositoriesFolder` (`<id>.git`), with the registry entry pointing there.
  Publishing an update = push the branch to that bare repository, then
  `Build-TMSRegistry.ps1 -RepositoryUrl <folder>/<id>.git -TmsExe <tms.exe>
  -PublishDirectory <registry folder>`.
- Before a product's first Smart Setup installation in an IDE, uninstall its
  hand-installed packages (*Component > Install Packages*): two copies conflict.
- A real install (`tms install <id>` from the user's Smart Setup root, the
  profile's `tms.smartSetupRoot`) registers packages in the IDE: only with the
  user's go-ahead. A root that already lists the registry needs no `server-add`.

## What Smart Setup 3.5 does with a registry (read in its sources, tag `3.5`)

- `VCS.Registry.pas` opens the zip, takes every entry whose file name is
  `tmsbuild.yaml` (`TPath.GetFileName`, so a backslash entry name is accepted on
  Windows), and reads its `application` section; the product id comes from the
  yaml, not from the folder name.
- The loop over the entries sits in one `try`: a single entry that fails to load
  (`Invalid tag "homepage" for section "application"`) raises "Error loading
  server <name>", and **no product of that registry** can be listed or installed.
  Check every definition before it enters the shared zip (the convention check
  refuses `homepage`; `merge-tms-registry.ps1` too).
- `vcs protocol` defaults to git (`GetProtocolFromString(..., DefaultIsGit =
  true)`).
- `file:///X:/x.zip` becomes `X:/x.zip` (the leading `/` is dropped only before
  `X:/`); `file:///X:\x.zip` stays `/X:\x.zip` and is not found. Git Bash also
  eats unquoted backslashes.
- `delphi13+` makes the loader take the release after Delphi 13, which 3.5 does
  not have: "Range check error". The main branch fixes it; 3.5 needs one line per
  release.
- `tms server-add` never replaces a server: it fails with `Server "<name>" is
  already added in tms.config.yaml.`; `tms server-remove <name>` first.
- Registration writes "(Untitled)" for every Delphi package:
  `TDelphiInstaller.RegisterPackage` calls `IDEInfo.RegisterPackage(file,
  platform)` without a description, and `Deget.DelphiInfo.pas` then defaults to
  `'(Untitled)'` in `Known Packages` - it never reads the package's
  `{$DESCRIPTION}` or version info. Name them anyway (they are what an empty
  registry value would show and what consumers get), then after a real install
  write the registry value itself (`Set-ItemProperty` on
  `HKCU:\Software\Embarcadero\BDS\<nn>.0\Known Packages`, value name = the BPL
  path in `.tmssetup\build\bpl`). A later `tms build` rewrites "(Untitled)":
  redo the registry write after it.

## Installing for real without a registry (local bundle or clone)

`tms install <id>` needs a registry (remote or zip). Without one, install the
validated bundle by hand, IDE closed:

1. Copy the bundle (`Output\TMS\Bundle\<id>`, written by `Build-TMSBundle.ps1`)
   into `<Smart Setup root>\Products\<id>`, without its `.tmssetup` folder.
2. From the root, `tms build <id> -full`: it builds every package and registers
   the design one in the IDE (`Known Packages`, Library path, Browsing path,
   Debug DCU path), and hard-links the BPLs into `<root>\.tmssetup\build\bpl`.
3. Check the registration: `HKCU\Software\Embarcadero\BDS\<nn>.0\Known Packages`.

Alternatively, add the clone under `additional products folders` in the root's
`tms.config.yaml` (same drive as the Smart Setup folder), then `tms build
<product id>` from the root.

Running `tms build` in the repository folder itself fails first with "doesn't
look like a valid folder for TMS Smart Setup" - Smart Setup only scans folders
under its root, plus those `additional products folders`.

## Outputs and git

Smart Setup builds inside its clone, into `Package\<folder>\<platform>\<config>`;
the repository ignores those folders (`/Package/*/Win32`, `/Package/*/Win64`...) so a
clone used as a product folder stays clean.
