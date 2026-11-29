# Package projects that every store can build

Smart Setup, DPM and GetIt all compile the `.dproj` with MSBuild on the user's
machine, with no IDE session, no environment variable of yours, and their own
output folders. A package that only builds in your IDE is not publishable yet.

## Layout

- **One folder per Delphi release** under `Package\`, named after the package
  version: `Package\370`, or a pattern such as `Package\D370_Delphi13`
  (`PackageFolder` of `Product.psd1`). The folders are near-identical copies; a
  change to one usually goes to all.
- **A runtime package and a design package.** The runtime package holds the
  units; it `requires rtl` (plus `vcl`, `fmx`, `dbrtl`... only what it uses). The
  design package holds the registration unit (and property or component editors),
  `requires designide` and the runtime package, and is built for Win32 (the scripts
  target the 32-bit IDE). No `dcl` prefix is needed. A library without components
  can ship the runtime package alone (`DesignPackage = ''`).
- A `.groupproj` with both (runtime first) helps users who build by hand.
- Keep the `.res` of each package tracked: the stores pack and rebuild it. MSBuild
  rewrites it in place (without version info for macOS/Linux), so a script that
  builds through MSBuild restores the original bytes afterwards
  (`Build-PackageProjects.ps1`, unless `-KeepResources`).

## The `.dpk`

- `{$DESCRIPTION '...'}`, `{$RUNONLY}` or `{$DESIGNONLY}`, `{$IMPLICITBUILD OFF}`.
- **`{$LIBSUFFIX}`** makes the file name carry the release (`WidgetsRT370.bpl`), so
  several Delphi versions coexist. Two ways (`LibSuffix` of `Product.psd1`):
  - `Pinned`: `{$LIBSUFFIX '370'}` in the `.dpk` and `<DllSuffix>370</DllSuffix>`
    in the `.dproj`, per folder;
  - `Auto`: `{$LIBSUFFIX AUTO}` and `<DllSuffix>$(Auto)</DllSuffix>`, from Delphi 11;
    Delphi 10.4 has no AUTO, its folder stays pinned to `'270'`.
  The suffix matters to every store: GetIt installs
  `$(BDSCOMMONDIR)\Bpl\<design><suffix>.bpl`, DPM looks for
  `<project><suffix>.bpl`, and the output checks of the scripts expect it.
- Conditional `contains` or `requires` clauses (`{$IFNDEF LINUX}`) compile in the
  IDE, MSBuild and DPM, but Smart Setup 3.5 regenerates the clauses without
  directives: keep that platform out of `tmsbuild.yaml` (`TmsExcludedPlatforms`),
  say why in a comment there, and list the units it leaves out in `UnitsNotOn`.
- Units in `contains` with `in '..\..\Source\<unit>.pas'` paths relative to the
  package folder.

## The `.dproj`

- **DCU output**: `<DCC_DcuOutput>..\..\Lib\37.0\$(Platform)\$(Config)</DCC_DcuOutput>`
  with the product version written literally per folder (21.0, 22.0, 23.0, 37.0).
  Not `$(ProductVersion)`: command-line MSBuild evaluates the project before
  `CodeGear.Common.Targets` defines it, and the path loses its version. Not an
  external variable such as `BDSVERLIB`: users do not have it. The GetIt library
  paths point at this folder.
- **BPL and DCP**: leave them to the IDE defaults (`$(BDSCOMMONDIR)\Bpl`,
  `\Dcp`). Smart Setup ignores the project paths anyway and builds into
  `Package\<folder>\<platform>\<config>` (ignore it in git: `/Package/*/Win32`,
  `/Package/*/Win64`...; also `/Lib/` and `/Output/`).
- **Configurations** `Release` and `Debug`, both kept: GetIt compiles both, and
  the Debug DCUs serve the debug DCU path.
- **Platforms**: the runtime package enables every supported platform
  (`<Platform value="Win64">True</Platform>`, and a `Base_<platform>` configuration
  for macOS and Linux) and lists them in `TargetedPlatforms` (Win32 0x1, Win64 0x2,
  OSX64 0x1000, OSXARM64 0x20000, Linux64 0x80); the IDE offers the components for
  those platforms, and Smart Setup reads the list. The design package enables Win32.
- **Version info**, so that the BPL carries a version resource (the IDE's
  package list, the About box, Windows' file properties, the splash screen code
  that reads it):
  - the `.dpk` links its resource file: `{$R *.res}` right after `package X;`
    (a generator writing the `.dpk` must emit it, or the BPLs have no version);
  - the `.dproj` sets `<VerInfo_IncludeVerInfo>true</VerInfo_IncludeVerInfo>`;
  - `FileVersion` and `ProductVersion` in `VerInfo_Keys` are `X.Y.Z.0`, equal to
    `version.txt`. Command-line MSBuild takes **both** the fixed version and the
    strings from that `FileVersion` key (measured with Delphi 13: changing only
    `VerInfo_Release` changes nothing in the BPL);
  - `VerInfo_MajorVer`, `VerInfo_MinorVer`, `VerInfo_Release`, `VerInfo_Build`
    equal to the same version (an absent one is the IDE default, 1.0.0.0): the IDE
    shows and saves those numbers, so keep them in step rather than trusting the
    keys alone;
  - macOS bundle versions (`CFBundleVersion`...) in `VerInfo_Keys`, when present,
    equal `X.Y.Z`;
  - MSBuild writes the version resource into `<package>.res` at each build, byte
    for byte the same while the version stays. Keep the `.res` tracked and commit
    it after a version change (`Build-PackageProjects.ps1 -KeepResources`): the dcc
    command-line builds link the committed file, and a store's clone stays clean
    after its build. `Get-ResourceFileVersion` reads the fixed version out of a
    `.res`, which lets the convention check catch a stale one;
  - the same `.res` also carries a `PLATFORMTARGETS` resource, the project's
    `TargetedPlatforms` mask, which the IDE reads from the BPL to offer the
    components per platform. MSBuild rewrites it too, so a `.res` committed before
    the platforms changed keeps the old mask (seen with Delphi 12 and 13; the
    `.res` of 10.4 and 11 folders may have none): after changing platforms, also
    run `Build-PackageProjects.ps1 -KeepResources` and commit the `.res`. The
    convention check does not compare it yet.
- Avoid stale `DCCReference`s to optional libraries: a `.dproj` the IDE created
  long ago may require packages the shipped `.dpk` does not.
- When the IDE must create the `.dproj` (a generated `.dpk`), open the `.dpk`
  once, save, then hand-edit to the rules above.

## Release tables

| Delphi | Studio / ProductVersion | CompilerVersion | Package version | Smart Setup IDE | DPM compiler |
|---|---|---|---|---|---|
| 10.4 Sydney | 21.0 | 34.0 | 270 | `delphisydney` | `10.4` |
| 11 Alexandria | 22.0 | 35.0 | 280 | `delphi11` | `11.0` |
| 12 Athens | 23.0 | 36.0 | 290 | `delphi12` | `12.0` |
| 13 Florence | 37.0 | 37.0 | 370 | `delphi13` | `13.0` |

| Platform | Compiler | Smart Setup | DPM | Package file |
|---|---|---|---|---|
| Win32 | `dcc32.exe` | `win32intel` | `Win32` | `<name><suffix>.bpl` |
| Win64 | `dcc64.exe` | `win64intel` | `Win64` | `<name><suffix>.bpl` |
| OSX64 | `dccosx64.exe` | `macos64intel` | `MacOS64` | `bpl<name><suffix>.dylib` |
| OSXARM64 | `dccosxarm64.exe` | `macos64arm` | `MacOSARM64` | `bpl<name><suffix>.dylib` |
| Linux64 | `dcclinux64.exe` | `linux64` | `Linux64` | `bpl<name><suffix>.so` |

- Delphi 10.4 has no macOS ARM compiler. macOS and Linux need the platform SDK
  imported in the IDE's SDK Manager (the stores skip a platform without one);
  Linux also needs the Enterprise or Architect edition.
- The Linux linker leaves `<package>_nonshared.a` beside the project whatever the
  output options: a build script removes it afterwards.
- A new Delphi release: one line in `Get-ReleaseTable` (`BuildTools.ps1`), copy the
  newest package folder, set its literal DCU path, suffix and project GUID if
  needed, add the release to `DelphiVersions` of `Product.psd1`, one line to
  `tmsbuild.yaml` (`package folders`) and one `targetPlatforms` entry to the
  `.dspec`. The convention check lists whatever is still missing.

## Builds the scripts run

- **dcc** (`Build-Packages.ps1`): `dcc32 -B -Q -NS<UnitScopes> -U<sources>;<out>
  -I<sources> -LE<out> -LN<out> -N0<out> <pkg>.dpk`; quick, but not what the stores
  run.
- **MSBuild** (`Build-PackageProjects.ps1`): from the RAD Studio environment
  (`rsvars.bat` values), with `BDSVERLIB` removed, every `DCC_*Output` redirected
  to a scratch folder and `DCC_UnitSearchPath` set to it; it then checks the
  expected `.dcu`, `.dcp` and suffixed packages exist (a missing
  `CodeGear.Delphi.Targets` makes MSBuild "succeed" without compiling).
- Direct `dcc32` builds must never write to `$(BDSCOMMONDIR)\Bpl`: pass `-LE` and
  `-LN` to a local folder, or an installed copy gets overwritten.
