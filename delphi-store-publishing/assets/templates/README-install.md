## Installation

{{Name}} supports Delphi {{DelphiVersions}} on {{Platforms}}. Pick one channel; do
not mix them for the same Delphi version (uninstall the packages installed by another
channel or by hand first: two copies of a package conflict in the IDE).

### TMS Smart Setup

```text
tms server-add {{RegistryName}} zipfile {{RegistryUrl}}
tms install {{TmsId}}
```

`server-add` is needed once per Smart Setup folder. `tms update` later installs new
versions.

### DPM (Delphi Package Manager)

```text
dpm sources add -name={{DpmSourceName}} -source={{DpmSource}}
dpm install {{DpmId}} .\MyProject.dproj
```

### GetIt (RAD Studio 11 and later)

Download the GetIt package of the release, unzip it, then in the IDE choose
*Tools > GetIt Package Manager > Load Local Package* and pick
`{{Name}}-Delphi<version>.json`. Loading local packages needs an active Update
Subscription.

### By hand

1. Open `Package\<folder of your Delphi version>\{{RuntimePackage}}.dproj`, build it
   for every platform you use (Release and Debug).
2. Open `{{DesignPackage}}.dproj` in the same folder, build it for Win32 and choose
   *Install*.
3. Add `Lib\<ProductVersion>\<platform>\Release` to the library path of each platform
   (*Tools > Options > Language > Delphi > Library*), `...\Debug` to the debug DCU
   path, and `{{SourceFolder}}` to the browsing path.

| Delphi | Package folder | Library folder |
|---|---|---|
| 13 | `Package\370` | `Lib\37.0` |
