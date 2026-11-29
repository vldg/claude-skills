# Claude skills

Agent skills for [Claude Code](https://claude.com/claude-code), each in its own
folder with a `SKILL.md`.

| Skill | What it does |
|---|---|
| [delphi-store-publishing](delphi-store-publishing/SKILL.md) | Prepares, validates and publishes a Delphi component or library on TMS Smart Setup, DPM and GetIt. It covers the version file, license, README installation sections, palette icons, store-proof package projects (`.dpk`/`.dproj`, LIBSUFFIX, DCU output) and PowerShell scripts that check and build everything in isolation. |

## Installing a skill

Claude Code reads personal skills from `~/.claude/skills/<name>/SKILL.md`, and
project skills from `<project>/.claude/skills/<name>/SKILL.md`. Clone this repository,
then link the skill folder there, so that `git pull` updates it.

Windows (PowerShell):

```powershell
git clone https://github.com/vldg/claude-skills.git
New-Item -ItemType Junction -Path "$env:USERPROFILE\.claude\skills\delphi-store-publishing" -Target "$PWD\claude-skills\delphi-store-publishing"
```

macOS or Linux:

```sh
git clone https://github.com/vldg/claude-skills.git
ln -s "$PWD/claude-skills/delphi-store-publishing" ~/.claude/skills/delphi-store-publishing
```

Copying the folder into `~/.claude/skills/` works too, without updates.

## delphi-store-publishing

- **Stores**:
  - TMS Smart Setup: `tmsbuild.yaml`, a private zipfile registry shared by several products.
  - DPM: the `.dspec` file and folder sources.
  - GetIt: local packages for RAD Studio 11 and later.
- **Targets**: Delphi 10.4 to 13, Win32, Win64, macOS (Intel and ARM) and Linux64. LIBSUFFIX can be pinned or `AUTO`, and a library may have no design-time package.
- **Your values stay yours.** The skill holds no vendor name, license, id prefix, URL
  or path. On first use it detects what it can: git identity and remote, an existing
  LICENSE, the Delphi releases installed, `tms.exe` and `dpm.exe`. It asks you to
  confirm, then writes a profile to `~/.claude/delphi-store-publishing/profile.json`,
  or to `<repository>/.claude/delphi-store-publishing.json` for a team. See
  [references/profile.md](delphi-store-publishing/references/profile.md) and
  [assets/profile.example.json](delphi-store-publishing/assets/profile.example.json).
- **Templates** ([assets/templates](delphi-store-publishing/assets/templates)): the
  definition files and a set of product-neutral PowerShell scripts. They run on
  Windows PowerShell 5.1 or PowerShell 7 and read every product value from
  `Scripts/Product.psd1`. They provide:
  - a convention check across the definitions, package projects, `.res` versions
    and version constants;
  - dcc and MSBuild builds;
  - a Smart Setup bundle and registry;
  - DPM pack and cache install;
  - a GetIt package.

  Every build runs in the project's `Output\` folder, with a private Smart Setup
  root and a private DPM cache, and registers nothing in the IDE.
- **Real installations and pushes** (`tms install`, loading a GetIt package, `git push`
  to a store remote) happen only when you ask for them.
- **Requirements**: Windows with RAD Studio or Delphi. You also need TMS Smart Setup
  (`tms.exe`) and DPM (`dpm.exe`) for those two stores. Tested with Delphi 13, TMS
  Smart Setup 3.5 and DPM 1.0.363.

## License

MIT, see [LICENSE](LICENSE).
