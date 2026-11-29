# The validation scripts

All live in the project's `Scripts\` (copied from `assets/templates/Scripts/`),
dot-source `BuildTools.ps1`, read the product from `Product.psd1`, write only to
`Output\` (ignored by git), and accept `-Results` (a `List[object]`) so a runner can
collect `Name`, `Passed`, `Seconds`, `Log` and `Error` per step.

| Script | Does | Leaves outside `Output` |
|---|---|---|
| `Product.psd1` | the product's settings (below) | - |
| `BuildTools.ps1` | shared functions (below); no product value | - |
| `Invoke-StoreValidation.ps1 [-TmsExe] [-DpmExe] [-Skip ...]` | runs the steps below in order, writes `Output\results.json`, exits 1 on a failure | what the steps leave |
| `Build-Packages.ps1` | dcc builds of the `.dpk` (Windows) | nothing |
| `Build-PackageProjects.ps1 [-KeepResources]` | MSBuild builds of the `.dproj`, outputs redirected, `.res` restored; `-KeepResources` (first setup, version bump) checks the `.res` versions after the build instead of before | with `-KeepResources`, the `.res` the Windows builds wrote: commit them |
| `Build-TMSBundle.ps1 -TmsExe` | `tms build -full` of the publishable copy in a private root | nothing |
| `Build-TMSRegistry.ps1 [-RepositoryUrl] [-TmsExe] [-PublishDirectory]` | the registry zip; with `-TmsExe` an isolated install from it, checked against the remote head | with `-PublishDirectory`, the product merged into that folder's registry zip |
| `Build-DPMPackage.ps1 -DpmExe [-PublishDirectory]` | pack, push to a private feed, `dpm cache install` in a private cache | `%APPDATA%\.dpm\trust-state.yaml`; the `.dpkg` files, with `-PublishDirectory` |
| `Build-GetItPackage.ps1` | zip, license, image and JSON per release, checked statically | nothing |
| `Build-ComponentIcons.ps1 [-ResourcesOnly]` | draws the icons, writes the `.rc`, compiles the `.dcr` | rewrites tracked images and `.dcr`: commit them |

Every script takes `-DelphiVersion` (a release of `Product.psd1`, the newest by
default) and `-Platforms` (the product's Windows platforms by default; a platform
the release has no compiler for, or that the product does not list, fails at once).

## `Product.psd1`

| Setting | Meaning |
|---|---|
| `Description`, `Vendor`, `VendorUrl`, `ProjectUrl`, `License`, `LicenseFile` | store listings (GetIt); `License` must equal the one of `tmsbuild.yaml` and the `.dspec` |
| `SourceFolder`, `RuntimePackage`, `DesignPackage` | the source folder and the package names (`DesignPackage = ''`: no design package) |
| `RuntimeFramework`, `DesignFramework` | the `tmsbuild.yaml` framework of each package (`rtl`/`vcl`/`fmx`) |
| `PackageFolder` | folder of a release under `Package\`: `{Package}` (370) and `{Delphi}` (13) are replaced |
| `LibSuffix` | `Pinned` or `Auto` (see `package-projects.md`) |
| `DelphiVersions`, `Platforms` | the releases with a package folder, the platforms of the runtime package |
| `TmsExcludedPlatforms` | platforms left out of `tmsbuild.yaml` |
| `RuntimeUnits`, `DesignUnits`, `UnitsNotOn` | the `.dcu` every build must produce, and those a platform must not have |
| `VersionConstants` | `@{ File; Pattern }` per version constant of the sources, checked against `version.txt` |
| `UnitScopes` | `-NS` of the dcc builds |
| `RegistrationUnit`, `Components`, `IconColor`, `ProductIcon` | the icons and the 128-pixel image of DPM and GetIt |
| `GetItDelphiVersions`, `GetItContent` | the GetIt releases (11 and later by default) and the zip content |
| `RegistryName`, `DpmSourceName` | the names consumers use (`tms server-add`, `dpm sources add`) |

`Get-Product` refuses unknown settings, unknown releases or platforms, and a file
that still holds a `{{...}}` placeholder.

## `BuildTools.ps1`

- `Get-ReleaseTable`, `Get-PlatformTable`: the release and platform tables (a new
  Delphi release is one line).
- `Get-Product`, `Get-DelphiSettings <version>` (bin folder, versions, package
  folder, suffix, Smart Setup and DPM names, cross compilers), `Get-PlatformInfo`,
  `Get-ReleasePlatforms`, `Get-PackageProjects`, `Resolve-DelphiVersion`,
  `Resolve-Platforms`, `Get-PackageFileName`.
- `Invoke-LoggedTool` (runs a native tool, writes its log, checks exit code and an
  optional success marker) and `Invoke-LoggedCheck` (a script block), both
  recording results.
- `Get-ProductVersionLine` (parses `version.txt`), `Get-ResourceFileVersion`
  (the fixed version of a compiled `.res`, from its `VS_FIXEDFILEINFO`).
- `Test-PackageProjectConventions`: the static check every script runs first, over
  every release of `Product.psd1` whether its compiler is installed or not:
  `tmsbuild.yaml` (id, version file, license, packages, framework platforms and
  `ide since`, release folders, no `homepage`, no `delphiNN+`); the `.dspec` (id,
  file name, version, license, icon, releases with platforms and folder, projects);
  each `.dproj` and `.dpk` (DCU output, configurations, LIBSUFFIX/DllSuffix, version
  keys and `VerInfo_*` numbers, `VerInfo_IncludeVerInfo`, macOS bundle versions,
  platforms, `TargetedPlatforms`, `{$R *.res}`, no `BDSVERLIB`); each `.res`'s
  version; the `VersionConstants`. Then `Test-ProductConventions` from
  `Product.Checks.ps1`, if the product has one.
- `Copy-PublishableFiles` (git ls-files copy), `Get-MissingPackageOutputs`.
- RAD Studio: `Get-RadStudioEnvironment`, `Set-ProcessEnvironment`,
  `Test-DelphiCompiler`, `Get-DefaultPlatformSdk`.
- Smart Setup: `Resolve-TmsExecutable`, `Get-TmsProduct`, `Set-TmsRegistryEntry`
  (add or replace one product of a registry zip, keeping the others),
  `Get-TmsRegistryProducts`, `Write-TmsConfiguration` (private root),
  `Assert-TmsPlatforms`, `Test-TmsOutputs`.
- DPM: `Resolve-DpmExecutable`, `Get-DpmPackage`, `Write-DpmConfiguration`,
  `Test-DpmOutputs`.

## Setting them up for a product

1. Copy `assets/templates/Scripts/` into the project's `Scripts\` (keep a script the
   project already has only if it does more; then port the template's checks to it).
   The usual case is an icon script that draws real artwork or serves several
   registration units (`ide-integration.md`). Functions a project's own scripts or
   tests took from an older `BuildTools.ps1` (a demo helper, for instance) move to a
   project-only file that those scripts dot-source after `BuildTools.ps1`: the
   template's `BuildTools.ps1` stays unchanged.
2. Fill in `Product.psd1` from the profile and the project: no `{{` may remain.
3. Product-specific checks (a `{$IFDEF}` the packages need, a generated file that
   must match) go to `Scripts\Product.Checks.ps1`:

   ```powershell
   function Test-ProductConventions {
       param([string]$Repository, $Product)
       # Return one line per problem; nothing when all is well.
   }
   ```

4. Run `Test-PackageProjectConventions` (any script does) until it passes, then
   the others. Test a new check by breaking its rule in a scratch copy: it must
   name the file and the rule.

Do not edit `BuildTools.ps1` or the `Build-*.ps1` scripts for one product; a fix
that every product needs goes into the template too.

## Order and reading failures

1. `Test-PackageProjectConventions` (any script runs it): a list of mismatches,
   one per line; fix the file it names.
2. Package builds (dcc, then MSBuild).
3. `Build-TMSBundle.ps1`, `Build-DPMPackage.ps1`, `Build-GetItPackage.ps1`
   (`Invoke-StoreValidation.ps1` runs 1 to 3).
4. After a push: `Build-TMSRegistry.ps1 -TmsExe`.

Each tool's full output is in its log under `Output\...`; the console shows the
output only on failure. A tool can exit 0 and still fail: the success markers
(`<name> <version> -> OK.` for Smart Setup) and the output checks exist for that.
Run the scripts from Windows PowerShell or PowerShell 7 at a prompt
(`.\Scripts\Invoke-StoreValidation.ps1 -Skip DPM`); `powershell -File` passes an
array parameter as one string, use `-Command` for that.

To check Windows PowerShell 5.1 compatibility from PowerShell 7, call
`powershell.exe -NoProfile -Command "& '.\Scripts\<script>.ps1' ..."` directly, not
through `Start-Process`: `Start-Process` hands 5.1 the `PSModulePath` of PowerShell 7,
whose module folders 5.1 cannot load, and the scripts then fail with
`Import-PowerShellDataFile` not recognized (in `Get-Product`) although nothing is wrong
with them.
