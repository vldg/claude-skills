# GetIt local packages

The format is the DocWiki's "GetIt Local Files" guide (RAD Studio 11 and later).
The DocWiki is behind a bot check that blocks automated fetches: ask the user to
save the page into `Output\` if its details are needed.

## What `Build-GetItPackage.ps1` writes (`Output\GetIt`)

The script reads its values from `Product.psd1` (`Vendor`, `VendorUrl`,
`ProjectUrl`, `License`, `Description`, `ProductIcon`, `GetItContent`,
`GetItDelphiVersions`) and from `tmsbuild.yaml` (the display name).

- `<Name>-X.Y.Z.zip`: the package content **at the zip root** (action paths are
  relative to the extracted folder): the source folder, `Package/`, `LICENSE`,
  `README.md`, `version.txt`, plus whatever the build needs (documentation, the PNG
  icons): `GetItContent`. Entries are named with forward slashes, written one by one
  with `CreateEntryFromFile`: under Windows PowerShell 5.1,
  `ZipFile.CreateFromDirectory` stores backslashes, which the zip format does not
  allow.
- `LICENSE.txt` (a copy of `LicenseFile`) and an image (`<Name>.png`, the
  128-pixel `ProductIcon`).
- One `<Name>-Delphi<n>.json` per Delphi release (annotated here; the real file
  has no comments):

```text
{
  "Id": "acmewidgetsD13",           // letters and digits only, unique per release
  "Name": "Widgets", "Version": "1.0.0", "Description": "...",
  "Vendor": "<vendor.name>", "VendorUrl": "https:\/\/www.example.com",
  "ProjectUrl": "https:\/\/github.com\/acme\/widgets",
  "Image": "Widgets.png", "License": "LICENSE.txt", "LicenseName": "<license.id>",
  "Url": "Widgets-1.0.0.zip", "Modified": "<last commit date>",
  "RequireElevation": "0", "AllUsers": "0",
  "Actions": [ ... ]
}
```

Strings escape `/` as `\/`, as the guide asks for URLs and paths.

## Actions

| Event (`Type`) | When | Actions |
|---|---|---|
| 2 | after download | `CompileProject` runtime `.dproj`, platforms `Win32;Win64`, `Debug;Release`; then design `.dproj`, `Win32`, `Release` |
| 4 | after install | `InstallPackage $(BDSCOMMONDIR)\Bpl\<design><suffix>.bpl`; `AddOptionPath` per platform: `Lib\<ver>\<platform>\Release` to `cPasLibraryPath`, `\Debug` to `cPasDebugDCUPath`, the source folder to `cPasBrowsingPath` (personality `Delphi.Personality`) |
| 5 | before uninstall | `UninstallPackage`, `RemoveOptionPath` for each path, `CleanProject` design then runtime |

`ActionId`s: AddOptionPath 1, RemoveOptionPath 2, CompileProject 6,
InstallPackage 7, UninstallPackage 8, CleanProject 29. Every action has a unique
`Id`, `"RequireElevation": "0"`, its `Parameter` list and a `Description`.

- Debug **then** Release: both configurations compile into the shared default
  `$(BDSCOMMONDIR)` BPL and DCP folders, so the last one wins; Release must be it.
- The library paths point at the `.dproj` DCU output
  (`..\..\Lib\<ver>\$(Platform)\$(Config)`, see `package-projects.md`): the
  script checks that the runtime project really writes there.
- A library without design package (`DesignPackage = ''`) gets no install or
  uninstall action, only the compile and path actions.
- A definition for Win32 and Win64 with a design package has 18 actions.

## Static checks the script makes

Id format and uniqueness, the referenced zip/license/image exist, `Vendor` and
`LicenseName` set, no zip entry named with a backslash, unique action ids, each
`ActionId` matches its `ActionName`, events only 2/4/5, every compiled project is in
the zip, each project enables the platforms it is compiled for.

## Loading it (the user does this)

- In the IDE: *Tools > GetIt Package Manager > Load Local Package*, pick the JSON.
  It needs an active Update Subscription. `GetItCmd` cannot load local packages.
- Remove hand-installed packages of the product first (*Component > Install
  Packages*), or the two copies conflict.
- Observed in Delphi 13: the catalog folder is named after the Id and the paths
  resolve under `$(BDSCatalogRepository)\<Id>`. Record in the project's docs which
  releases were loaded for real and whether uninstallation was tried.
