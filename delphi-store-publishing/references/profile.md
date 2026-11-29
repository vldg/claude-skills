# The publisher profile

The skill holds no publisher value: vendor name, license, ids, URLs, tool paths and
registries come from a profile, written once and reused for every product.

## Where it lives

Read the first that exists, in this order:

1. `<repository>/.claude/delphi-store-publishing.json`: a project or team profile,
   committed with the project. Any subset of the fields; it wins field by field
   over the next ones.
2. The file named by the `DELPHI_STORE_PROFILE` environment variable.
3. The user profile: `~/.claude/delphi-store-publishing/profile.json`
   (`%USERPROFILE%\.claude\delphi-store-publishing\profile.json` on Windows).

Never write a profile into the skill's own folder: the skill is shared as is, and
updating it would overwrite or publish the user's values.

## First use: asking for it

When no profile exists, set one up before anything else in the task, in one short
exchange:

1. **Detect first**, so that most answers are a confirmation:
   - `git config user.name`, `git remote -v` of the current project (the host and
     owner give the repository pattern);
   - an existing `LICENSE`, `tmsbuild.yaml`, `*.dspec` in the project or the user's
     other component projects (vendor, copyright, license, id prefix, URLs);
   - the Delphi releases installed (`${env:ProgramFiles(x86)}\Embarcadero\Studio\*\bin`,
     see the release table in `package-projects.md`);
   - `tms.exe` on the PATH (`Get-Command tms.exe`), else ask; `dpm.exe` on the PATH or
     in `%LOCALAPPDATA%\Programs\DPM Package Manager`, `%ProgramFiles(x86)%\DPM Package Manager`;
   - a Smart Setup root: a folder holding `tms.config.yaml`.
2. **Ask** (with the host's question tool when there is one), proposing the detected
   values, at most three rounds:
   - identity: vendor name, copyright holder, id prefix, vendor URL, repository URL
     pattern;
   - license: an SPDX id (MIT, Apache-2.0, MPL-2.0, BSD-3-Clause...) or a license
     text of their own (path to the file); never pick one for the user;
   - defaults: channels (Smart Setup, DPM, GetIt), Delphi releases, platforms,
     documentation language;
   - distribution, all optional: Smart Setup registry name and folder, a folder for
     bare repositories of products without a network remote, a DPM folder source to
     publish to, the user's reference projects (products already published, to read
     first).
3. **Write** the user profile (or the project profile if the user wants it shared
   with the project), show its path in one line, and go on with the task.

When a later task needs a field the profile lacks, ask for that field only and add it.
When the user corrects a value during a task ("the license is Apache now"), update the
profile too. A value the user gives for one product only goes to that product's files,
not to the profile.

## Fields

`assets/profile.example.json` is a complete example. Empty strings mean "not set".

| Field | Used for |
|---|---|
| `vendor.name` | `company name` (tmsbuild.yaml), `authors` (.dspec), `Vendor` (GetIt, `Product.psd1`) |
| `vendor.copyright` | `copyright` (both definitions), the LICENSE line, the About box |
| `vendor.url` | `projectUrl` (.dspec), `VendorUrl` (GetIt) |
| `vendor.idPrefix` | Smart Setup ids `<idPrefix>.<product>`, lowercase; also `version.txt` |
| `vendor.dpmIdPrefix` | DPM ids `<dpmIdPrefix>.<Product>` and the `.dspec` file name |
| `license.id` | `license` (both definitions, `Product.psd1`), `LicenseName` (GetIt) |
| `license.file` | a license text to copy into `LICENSE` instead of the standard text of `license.id` |
| `repository.urlPattern` | `repositoryUrl` (.dspec), `ProjectUrl` (GetIt); `{repo}` is the repository name |
| `docs.language` | language of the README sections and docs the skill writes |
| `defaults.channels` | the stores to prepare: `tms`, `dpm`, `getit` |
| `defaults.delphiVersions`, `defaults.platforms` | proposed for a new product, then `Product.psd1` decides |
| `defaults.sourceFolder`, `packageFolder`, `libSuffix`, `runtimeSuffix`, `designSuffix`, `iconColor` | proposed values of `Product.psd1` and package names (`<Name>RT`, `<Name>DT`) |
| `tms.exe` | `-TmsExe` of the scripts when `tms.exe` is not on the PATH |
| `tms.smartSetupRoot` | the user's real Smart Setup folder (real installs only, with their go-ahead) |
| `tms.registryName`, `tms.registryFolder` | `RegistryName` of `Product.psd1`; `-PublishDirectory` of `Build-TMSRegistry.ps1` |
| `tms.bareRepositoriesFolder` | where products without a network remote get a bare repository (`<id>.git`) that the registry points at |
| `dpm.exe`, `dpm.sourceName`, `dpm.publishFolder` | `-DpmExe`; `DpmSourceName`; `-PublishDirectory` of `Build-DPMPackage.ps1` |
| `referenceProjects` | `[{ "path": "...", "notes": "..." }]`: products already published, read before writing anything |
| `notes` | facts about this machine worth keeping (what was installed for real, quirks seen) |

## License

`license.id` is written as is in `tmsbuild.yaml`, the `.dspec` and `Product.psd1`
(the convention check compares them). For an SPDX license, write its standard text in
`LICENSE` with the year and `vendor.copyright`; for `license.file`, copy that file. GetIt
ships `LICENSE` as `LICENSE.txt`. Do not choose or change a license for the user.
