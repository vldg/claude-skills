# Templates

A working store setup, product-neutral: copy what the project lacks, fill in the
`{{...}}` placeholders, and nothing else. The scripts are the same for every product:
what differs lives in `Scripts\Product.psd1` and in the definition files.

| File | Goes to | Notes |
|---|---|---|
| `Scripts\Product.psd1` | `Scripts\` | every product value the scripts need: packages, releases, platforms, unit sample, icons, GetIt content, registry name |
| `Scripts\BuildTools.ps1` | `Scripts\` | shared functions, release and platform tables, the convention check; no product value |
| `Scripts\Build-Packages.ps1` | `Scripts\` | dcc builds of the `.dpk` (Windows) |
| `Scripts\Build-PackageProjects.ps1` | `Scripts\` | MSBuild builds of the `.dproj`, outputs redirected, `.res` restored (`-KeepResources` after a version bump) |
| `Scripts\Build-TMSBundle.ps1` | `Scripts\` | `tms build -full` of the publishable copy in a private root |
| `Scripts\Build-TMSRegistry.ps1` | `Scripts\` | private zipfile registry, isolated install from the pushed state, merge into a shared registry |
| `Scripts\Build-DPMPackage.ps1` | `Scripts\` | `dpm pack`, private folder source and cache, `dpm cache install` |
| `Scripts\Build-GetItPackage.ps1` | `Scripts\` | GetIt local package (zip, license, image, one JSON per release), checked statically |
| `Scripts\Build-ComponentIcons.ps1` | `Scripts\` | monogram palette icons, `.rc` and `.dcr` of one registration unit (`-ResourcesOnly` keeps hand-drawn images); a product with its own drawing script or several registration units keeps its script (`references/ide-integration.md`) |
| `Scripts\Invoke-StoreValidation.ps1` | `Scripts\` | runs every validation, writes `Output\results.json` |
| `tmsbuild.yaml` | root | Smart Setup definition |
| `Product.dspec` | root, renamed `<DpmId>.dspec` | DPM definition |
| `version.txt` | root | `<Smart Setup id>: X.Y.Z` |
| `README-install.md` | the project's `README.md` | one installation section per channel |
| `Source\Product.Reg.pas` | the source folder, renamed `<RegistrationUnit>.pas` | registration unit with splash screen and About box entry |

No license text: write the one the profile names (see `references/profile.md`).

## Placeholders

| Placeholder | Example | Where it comes from |
|---|---|---|
| `{{TmsId}}` | `acme.widgets` | `<profile idPrefix>.<product>`, lowercase |
| `{{DpmId}}` | `Acme.Widgets` | `<profile dpmIdPrefix>.<Product>` |
| `{{Name}}` | `Widgets` | display name, also the GetIt file names |
| `{{Version}}` | `1.0.0` | |
| `{{Description}}` | | one sentence |
| `{{Vendor}}`, `{{Copyright}}`, `{{VendorUrl}}`, `{{License}}` | | the profile |
| `{{ProjectUrl}}` | `https://github.com/acme/widgets` | the profile's repository pattern, or the remote |
| `{{RuntimePackage}}`, `{{DesignPackage}}` | `WidgetsRT`, `WidgetsDT` | the profile's suffixes, or the existing packages |
| `{{RuntimeUnit}}`, `{{DesignUnit}}`, `{{RegistrationUnit}}` | `Widgets.Core`, `Widgets.Reg` | the sources |
| `{{ComponentClass}}`, `{{COMPONENTCLASS}}`, `{{PalettePage}}`, `{{IconText}}`, `{{IconName}}` | `TWidget`, `TWIDGET`, `Widgets`, `W`, `Widget` | the registered component; `IconName` is the class without its `T` |
| `{{RegistryName}}`, `{{RegistryUrl}}`, `{{DpmSourceName}}`, `{{DpmSource}}` | | the profile's distribution settings |
| `{{Tag}}`, `{{Year}}`, `{{DelphiVersions}}`, `{{Platforms}}`, `{{SourceFolder}}` | | |

The templates target Delphi 13, Win32 and Win64, packages in `Package\370` with
LIBSUFFIX pinned to `'370'`. For other releases or platforms, change `Product.psd1`
first, then add one `package folders` line to `tmsbuild.yaml` and one
`targetPlatforms` entry to the `.dspec` per release; the convention check says what
is still missing.

After copying, search the project for `{{`: no match may remain. `Get-Product` refuses
to run while `Product.psd1` holds one.
