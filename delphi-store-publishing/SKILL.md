---
name: delphi-store-publishing
description: Prepare, validate and publish a Delphi component or library on the package stores - TMS Smart Setup (tmsbuild.yaml, private zipfile registry), DPM (.dspec, folder sources) and GetIt (local package JSON) - with its version file, license, README install sections, palette icons, package projects (.dpk/.dproj, LIBSUFFIX, DCU output) and isolated validation scripts. Use it whenever the user wants to publish, package, release, distribute or make installable a Delphi component, add a Delphi version or a platform to existing packages, bump a component's version, set up or update a private Smart Setup registry, or when tms, dpm, GetIt or an IDE package installation fails - even if they only say "release", "store", "catalogue", "installer" or "Smart Setup" for a Delphi project.
---

# Publishing a Delphi component on the package stores

A Delphi component is "published" when a developer can get it without opening its
packages by hand: through **TMS Smart Setup** (`tms install`), **DPM**
(`dpm install`), or a **GetIt** local package loaded in the IDE, and still by hand
for those who prefer. All three rebuild the packages from source on the user's
machine, so publishing is mostly about making the package projects buildable by
*other* tools, then describing them to each store, then proving it in isolation.

## Step 0: the publisher profile

Vendor name, copyright holder, license, id prefixes, URLs, tool paths and registries
are the user's, not the skill's. They live in a profile outside this folder
(`references/profile.md`):

1. `<repository>/.claude/delphi-store-publishing.json` (project or team), then
   `$DELPHI_STORE_PROFILE`, then `~/.claude/delphi-store-publishing/profile.json`.
2. **None found: set it up first.** Detect what can be detected (git identity and
   remote, an existing LICENSE or definition file, installed Delphi releases,
   `tms.exe`, `dpm.exe`), ask the user to confirm or complete it in one short
   exchange, write the user profile, say where in one line, then carry on.
3. A field the task needs is missing: ask for that one and add it.

Never guess a vendor, a license or an id prefix, and never write the profile into
the skill folder.

## Reference implementations

If the profile lists `referenceProjects` (the user's products that already went the
whole way), read the closest one before writing anything: its scripts, its
`CLAUDE.md`/`AGENTS.md` and `git log -- Scripts`; it may carry fixes and decisions
the templates lack. Otherwise start from `assets/templates/`, a complete
product-neutral setup whose scripts read every product value from
`Scripts/Product.psd1`.

## Workflow

1. **Take stock.** Read the project's `CLAUDE.md`/`AGENTS.md`, its package folder,
   its units, the Delphi versions installed (`Embarcadero\Studio\<nn>.0`) and
   targeted, the platforms, the git state and remotes (`git remote -v`). Agree
   with the user on the product id, display name, description and the Delphi
   versions and platforms to support before writing files.
2. **Make the package projects store-proof** (`references/package-projects.md`):
   one folder per Delphi release, runtime and design packages, `LIBSUFFIX`, a
   literal DCU output path, matching version info, Release and Debug.
3. **Write the shared metadata**: `version.txt`, `LICENSE` (the profile's license,
   `references/profile.md`), `README.md` with one installation section per channel
   (`assets/templates/README-install.md`, in the profile's documentation language),
   and the component icons (`references/ide-integration.md`).
4. **Describe the product to each store**: `tmsbuild.yaml`
   (`references/tms-smart-setup.md`), `<DPM id>.dspec` (`references/dpm.md`), and the
   GetIt JSON written by a script (`references/getit.md`).
5. **Add the validation scripts** (`references/validation-scripts.md`): copy
   `assets/templates/Scripts/`, fill in `Product.psd1` (the scripts themselves stay
   unchanged), then run them until all pass.
6. **Release** (checklist below), then **publish** what the user asks for.
7. **Record it** in the project's `CLAUDE.md`/`AGENTS.md`: what each script does,
   what was validated for real and when, what remains manual. Machine facts worth
   keeping across products (a tool path, a registry location) go to the profile's
   `notes`.

## Naming conventions

Values in angle brackets come from the profile.

| Item | Convention | Example |
|---|---|---|
| Vendor, copyright, license | the profile's `vendor` and `license`; the same license id in `tmsbuild.yaml`, the `.dspec` and `Product.psd1` | |
| Smart Setup product id | `<idPrefix>.<name>`, lowercase | `acme.widgets` |
| `version.txt` | one line `<Smart Setup id>: X.Y.Z` (Smart Setup's format) | `acme.widgets: 1.0.0` |
| DPM id and file | `<dpmIdPrefix>.<Name>`, file named exactly `<id>.dspec` at the root; DPM ids ignore case, so it is the Smart Setup id case aside | `Acme.Widgets.dspec` |
| GetIt id | letters and digits only, one per Delphi release (the scripts derive it) | `acmewidgetsD13` |
| Packages | `<Name><runtimeSuffix>` and `<Name><designSuffix>` | `WidgetsRT`, `WidgetsDT` |
| Package folder | `Package\<nnn>` (or a pattern such as `Package\D<nnn>_Delphi<n>`), `<nnn>` = package version (270, 280, 290, 370) | `Package\370` |
| Smart Setup registry | name `<registryName>`, one zip `<registryName>-registry.zip` listing every product of the publisher | `acme-registry.zip` |

## Ground rules, and why

- **Validate in isolation.** Every validation script copies the repository into
  `Output\` and runs the store tool with a private configuration: private Smart
  Setup root (servers off, `skip register: true`), private DPM config and cache,
  GetIt definitions checked statically. The user's IDE has real installations;
  a validation must be repeatable and must not register, unregister or overwrite
  anything. Installing for real is a separate step, done when the user asks.
- **Copy what git publishes, not the working tree** (`Copy-PublishableFiles`,
  from `git ls-files --cached --others --exclude-standard`). Stores see the
  repository as users clone it; this is how a forgotten `.res`, `.dcr` or `.inc`
  shows up before users hit it.
- **One version, checked everywhere.** `version.txt` drives Smart Setup; the
  convention check compares it with the `.dspec` version, the version info and
  `.res` of every package project (`X.Y.Z.0`) and the version constants of the
  sources. A release that changes one and not the others fails the check instead
  of shipping inconsistent binaries.
- **Stores rebuild from the `.dproj`** (Smart Setup, DPM, GetIt all call MSBuild),
  not from the `.dpk` alone: what builds in the IDE or with dcc can still fail
  there (an unset variable, an option set only in the IDE). Build the `.dproj`
  with MSBuild at least once (`Build-PackageProjects.ps1`).
- **Product values live in one place.** The scripts read `Scripts/Product.psd1`;
  product-specific checks go to an optional `Scripts/Product.Checks.ps1`. Fix a
  script bug in the script, for every product, never by special-casing a product.
- **Ask before anything that leaves the machine or the sandbox**: `git push`,
  copying a registry zip or `.dpkg` files to a share, a real `tms install`,
  loading a GetIt package in the IDE, uninstalling hand-installed packages.
- **Keep the scripts compatible with Windows PowerShell 5.1** and the files they
  write UTF-8 without BOM; collect native tools' output with `2>&1` and decide on
  the exit code yourself (5.1 turns any stderr line into an error record). Keep the
  scripts ASCII: 5.1 reads a BOM-less script in the ANSI code page.

## Store facts that bite

Each costs real time once; the references explain them.

- Smart Setup 3.5 rejects `homepage` (a key added after 3.5: the online schema of
  the main branch shows it, do not trust that schema for 3.5), fails with "Range
  check error" on `delphi13+` (it takes the release after Delphi 13, which 3.5
  does not know: one line per release instead), ignores the project output paths
  (builds into `Package\<folder>\<platform>\<config>`), rewrites the `.dpk`
  clauses without compiler directives (no `{$IFDEF}` survives: keep that platform
  out of its `rtl` platforms if the package needs one), scans every folder below
  its root (keep bundle and registry roots apart), wants forward slashes in a
  registry URL (`file:///X:/...`: it strips the leading `/` only before `X:/`),
  and registers every Delphi package with the description "(Untitled)" - it
  never reads the package's own description: write the `Known Packages` value
  after a real install (`references/tms-smart-setup.md`).
- Without a registry, a real install still works: copy the validated bundle into
  `<Smart Setup root>\Products\<id>`, then `tms build <id> -full` from the root,
  IDE closed (`references/tms-smart-setup.md`).
- A private registry zip holds `<product id>/tmsbuild.yaml` with `url:` (and
  `vcs protocol: git`, the default, written for clarity); Smart Setup clones the
  remote's default branch, so the registry validates what is pushed, not the
  working tree. **One bad entry takes the whole registry down**: Smart Setup reads
  the `application` section of every entry when it loads the server, and one
  failure (a `homepage` key) fails the server, every product with it. Several
  products share one zip: add or replace one entry (`Build-TMSRegistry.ps1
  -PublishDirectory`, which merges, or `scripts/merge-tms-registry.ps1`), never
  copy a one-product zip over it.
- `tms server-add` refuses a server name the root already declares (`tms
  server-remove` first to change its url); a root that already lists the registry
  needs nothing, `tms install <id>` is enough.
- DPM 1.0.363: `dpm push` wants a configured source *name*, not a folder; paths
  must stay under MAX_PATH; trust state always lands in
  `%APPDATA%\.dpm\trust-state.yaml`; `dpm cache install` builds only the platforms
  the IDE has an SDK for; `readme` and `icon` are packed by their fields (listing
  them again as `src` entries is refused); a design package without the `dcl`
  prefix is fine.
- Zip files written by Windows PowerShell 5.1 (`Compress-Archive`,
  `ZipFile.CreateFromDirectory`) name their entries with backslashes, which the
  zip format does not allow: write each entry with `/` (`CreateEntryFromFile`).
  Smart Setup happens to accept a backslash registry entry on Windows; other
  readers may not.
- GetIt local packages: RAD Studio 11 and later; Ids of letters and digits; the
  zip's entries at its root; actions on events 2 (after download), 4 (after
  install), 5 (before uninstall); runtime compiled Debug then Release because both
  land in `$(BDSCOMMONDIR)`; loading needs the IDE (*Load Local Package*) and an
  Update Subscription; `GetItCmd` cannot load local packages; the DocWiki sits
  behind a bot check (ask the user to save the page into `Output\`).
- DCU output must be a literal `..\..\Lib\<ProductVersion>\$(Platform)\$(Config)`:
  command-line MSBuild evaluates the project before `$(ProductVersion)` exists,
  and an environment variable such as `BDSVERLIB` is not set on users' machines.
- A BPL carries a version only if the `.dpk` links `{$R *.res}` and the `.dproj`
  sets `VerInfo_IncludeVerInfo`: MSBuild then writes the version resource into
  `<package>.res`, from the `FileVersion` of `VerInfo_Keys` (the `VerInfo_MajorVer`...
  numbers do not change what command-line MSBuild writes; keep them equal anyway,
  the IDE shows and saves them). The `.res` is rewritten byte for byte while the
  version stays, so commit it after a version change.

## Release checklist

1. Bump `version.txt`, the `.dspec` `version`, the version info of every `.dproj`
   (FileVersion and ProductVersion in `VerInfo_Keys`, and the four `VerInfo_*`
   numbers), and the version constants of the sources (`VersionConstants` of
   `Product.psd1`). Run `Build-PackageProjects.ps1 -KeepResources` so that the
   `.res` files carry the new version.
2. Run `Invoke-StoreValidation.ps1` (convention check, MSBuild builds, Smart Setup
   bundle, DPM package, GetIt package), and the project's own tests. Read each
   failing log's last lines, not just the exit code.
3. Commit everything in one commit; tag `vX.Y.Z` if the project tags releases.
4. With the user's go-ahead: push to the remotes the store points at (a bare
   repository or the hosted remote), then `Build-TMSRegistry.ps1 -RepositoryUrl
   <url> -TmsExe <tms.exe> -PublishDirectory <profile tms.registryFolder>`: it
   installs from the pushed state, checks the commit, and merges the product into
   the shared registry zip. `Build-DPMPackage.ps1 -PublishDirectory <profile
   dpm.publishFolder>`; give the GetIt output folder to the user.
5. Update the project's docs: the date and what was installed for real.

## References

- `references/profile.md` - the publisher profile: where it lives, how to set it up
  on first use, its fields, the license.
- `references/package-projects.md` - folder per release, `.dpk`/`.dproj`
  settings, LIBSUFFIX, DCU paths, platforms, release tables (10.4 to 13).
- `references/tms-smart-setup.md` - `tmsbuild.yaml`, bundle validation, private
  registry, publishing updates.
- `references/dpm.md` - `.dspec`, validation, folder sources, consumer commands.
- `references/getit.md` - local package format, actions, loading in the IDE.
- `references/ide-integration.md` - palette icons (`.dcr`), Lazarus, splash
  screen and About box.
- `references/validation-scripts.md` - the script set, `Product.psd1`, the order
  to run them, how to read their failures.
- `assets/templates/` - product-neutral scripts and definition files, with their
  placeholders (`assets/templates/README.md`).
- `assets/profile.example.json` - a complete profile.
- `scripts/merge-tms-registry.ps1` - list, add, replace or remove products in a
  shared Smart Setup zipfile registry.
