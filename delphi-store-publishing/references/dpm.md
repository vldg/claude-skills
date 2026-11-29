# DPM (Delphi Package Manager)

Docs: https://docs.delphi.dev/getting-started/creating-packages.html. Validated
with DPM 1.0.363. The scripts find `dpm.exe` on the PATH, in
`%LOCALAPPDATA%\Programs\DPM Package Manager\` or `%ProgramFiles(x86)%\DPM Package Manager\`;
otherwise pass `-DpmExe` (the profile's `dpm.exe`).

## `<id>.dspec` (repository root, exactly one)

```yaml
min dpm client version: 1.0

metadata:
  id: Acme.Widgets                # = version.txt's id, case aside; the file is named <id>.dspec
  version: 1.0.0                  # = version.txt
  description: ...
  authors:
    - <vendor.name>
  license: <license.id>
  copyright: <vendor.copyright>
  projectUrl: <vendor.url>
  repositoryUrl: <repository url>
  repositoryType: git
  icon: ./Resources/ComponentIcons/png/<Name>-128.png   # png or svg
  readme: ./README.md
  tags:
    - ...
  frameworks:
    - VCL

targetPlatforms:                  # one entry per Delphi release
  - compiler: 13.0
    platforms: [Win32, Win64]     # inline; + MacOS64, MacOSARM64, Linux64
    variables:
      packageFolder: 370

templates:
  - name: default
    source:
      - src: ./LICENSE
      - src: ./Source/*.pas
      - src: ./Source/*.inc
      - src: ./Source/*.dcr
      - src: ./Package/$packageFolder$/*.dpk
      - src: ./Package/$packageFolder$/*.dproj
      - src: ./Package/$packageFolder$/*.res
    build:
      - project: ./Package/$packageFolder$/<Name>RT.dproj
    design:
      - project: ./Package/$packageFolder$/<Name>DT.dproj
        platforms: [Win32]
```

- List every file type the packages need (`.dfm`, `.rc`, `.ico`...): DPM packs
  only what the template names. Do **not** list `README.md` or the icon as `src`
  entries: the `readme` and `icon` fields pack them already, and DPM refuses
  duplicate entries.
- No `dcl` prefix needed: DPM looks for `<project><lib suffix>.bpl`.
- The convention check verifies the id (case-insensitive) and the file name
  (case-sensitive), the version, the license, the icon file, each release's
  compiler, platforms (as a set) and `packageFolder`, no compiler beyond
  `Product.psd1`, and the build and design projects.

## Validation: `Build-DPMPackage.ps1 -DpmExe <dpm.exe>`

Everything under `Output\DPM`: `Source` (the publishable copy), `Packages` (the
`.dpkg` files), `Feed` (a private folder source), `Cache` (a private package
cache) and `dpm.config.yaml` (only those sources, that cache).

1. Convention check; refuse an output folder whose longest DPM cache path would
   exceed MAX_PATH (259 characters): DPM 1.0.363 is not long-path aware.
2. `dpm pack <spec> -outputFolder=... -configFile=...`: one `.dpkg` per compiler,
   named `<id>-<compiler>-<hash>-<version>.dpkg`.
3. `dpm push <file> -source=<configured source name> -configFile=...` (1.0.363
   takes a source *name*, not a folder path); it writes each package's SHA-256
   beside it.
4. `dpm cache install <id> -compiler=13.0 -version=X.Y.Z -sources=<name>
   -configFile=...`: DPM compiles with MSBuild, as on a user's machine, every
   declared platform the IDE has an SDK for, and skips the others.
5. Output check in `<cache>\<compiler>\<id>\<version>`: units and `.dcp` in
   `lib\<platform>`, packages in `bpl\<platform>`, the design package for Win32
   only.

DPM always records the package's trust state (unsigned) in
`%APPDATA%\.dpm\trust-state.yaml`, whatever the configuration: the one change a
validation leaves outside `Output`.

## Publishing

`-PublishDirectory <folder>` (the profile's `dpm.publishFolder`: a local folder or a
share) adds a second configured source for that folder and pushes the packages
there. Consumers:

```text
dpm sources add -name=<dpm.sourceName> -source=<folder holding the .dpkg files>
dpm install <DPM id> -compiler=delphi13.0
dpm install <DPM id> .\MyProject.dproj
```
