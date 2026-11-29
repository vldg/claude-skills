# Palette icons, splash screen and About box

## Component icons (`.dcr`)

The design package links a `.dcr` whose resources are named after the component
class in upper case (here `TWidget`):

```text
TWIDGET        BITMAP "..\Resources\ComponentIcons\bmp\TWidget.bmp"   // 24 x 24, palette
TWIDGET16_PNG  RCDATA "..\Resources\ComponentIcons\png\Widget-16.png"
TWIDGET_PNG    RCDATA "..\Resources\ComponentIcons\png\Widget-24.png"
TWIDGET32_PNG  RCDATA "..\Resources\ComponentIcons\png\Widget-32.png"
TWIDGET128_PNG RCDATA "..\Resources\ComponentIcons\png\Widget-128.png"
```

- The 24-pixel bitmap's lower-left pixel gives the transparent color (fuchsia
  `#FF00FF` by convention); the PNGs carry real alpha and serve the high-DPI
  palette of Delphi 11 and later, the splash screen and the About box. Every PNG,
  the 24-pixel `TWIDGET_PNG` too: a PNG saved with the fuchsia background shows a
  pink square in the palette. Check a corner pixel's alpha after drawing (the
  script does).
- The 128-pixel image doubles as the DPM `icon` and the GetIt `Image`
  (`ProductIcon` of `Product.psd1`; DPM also accepts SVG).
- Compile with `brcc32 -32 -fo<unit>.dcr <unit>.rc` from the folder of the
  `.rc` (paths in it are relative to it). Keep the `.rc`, the images and the
  `.dcr` tracked: stores rebuild the packages, they do not redraw icons.
- Include it from the registration unit only, so the runtime package carries no
  graphic resource:

  ```pascal
  {$IFNDEF FPC}
  {$R Widgets.Reg.dcr}    // the palette icons, drawn by Scripts/Build-ComponentIcons.ps1
  {$ENDIF}
  ```

- Drawing: `Build-ComponentIcons.ps1` draws a monogram per component of
  `Product.psd1` (`Components`: class and one to three letters, `IconColor`) with
  System.Drawing, no other tool, writes the `.rc` and compiles the `.dcr`. For
  artwork of your own, save the PNGs and the BMP under the same names and run it
  with `-ResourcesOnly`. Original artwork only: no logo or trademark of a third
  party.
- The template handles one registration unit (`RegistrationUnit`). A product whose
  icons come from its own drawing script, or whose components register from several
  units (optional packages, each with its `.dcr`), keeps that script as
  `Scripts\Build-ComponentIcons.ps1` instead of the template's. It takes its release
  and source folder from `Product.psd1` (`Resolve-DelphiVersion`, `SourceFolder`),
  and `Components` and `ProductIcon` still name the icons for DPM and GetIt. Never run
  the template's script over drawn artwork without `-ResourcesOnly`: it redraws every
  image as a monogram. Check a migration by redrawing in a scratch copy: the images,
  `.rc` and `.dcr` must come out byte for byte the same.
- Lazarus does not read the `.dcr` (hence the `{$IFNDEF FPC}`): without a Lazarus
  resource of its own the component gets the default palette icon there.

## Registration unit

```pascal
unit Widgets.Reg;
interface
procedure Register;
implementation
uses System.Classes, Widgets.Core;
procedure Register;
begin
  RegisterComponents('Widgets', [TWidget]);   // the palette page
end;
end.
```

Only the design package contains it (the stores build it for Win32 only: the
scripts target the 32-bit IDE).

## Splash screen and About box

The package shows on the IDE splash screen while the IDE starts and among the
installed products of *Help > About*, with its version read from the package's
version information. `assets/templates/Source/Product.Reg.pas` is a complete
registration unit doing it; the core, called from `initialization`:

```pascal
// SplashScreenServices exists only while the IDE starts.
procedure RegisterProductInfo;
var AboutServices: IOTAAboutBoxServices; Title: string;
begin
  try
    Title := Trim(ProductTitle + ' ' + PackageVersion);
{$IF CompilerVersion >= 35}
    // Delphi 11 and later pick among sizes for high DPI screens.
    ProductImages := [LoadPng('TWIDGET_PNG'), LoadPng('TWIDGET32_PNG'), LoadPng('TWIDGET128_PNG')];
    if Assigned(SplashScreenServices) then
      SplashScreenServices.AddPluginBitmap(Title, ProductImages);
    if Supports(BorlandIDEServices, IOTAAboutBoxServices, AboutServices) then
      AboutIndex := AboutServices.AddPluginInfo(Title, ProductDescription, ProductImages, False, ProductLicense);
{$ELSE}
    // A 24 x 24 bitmap whose lower-left pixel gives the transparent color.
    ProductBitmap := LoadBitmap(HInstance, 'TWIDGET');
    if Assigned(SplashScreenServices) then
      SplashScreenServices.AddPluginBitmap(Title, ProductBitmap);
    if Supports(BorlandIDEServices, IOTAAboutBoxServices, AboutServices) then
      AboutIndex := AboutServices.AddPluginInfo(Title, ProductDescription, ProductBitmap, False,
        ProductLicense, '', otaafIgnored);
{$IFEND}
  except
    // Only cosmetic: never prevent the components from loading.
  end;
end;
```

- Keep the images alive until `finalization`, where `UnregisterProductInfo` removes
  the About entry (`AboutServices.RemovePluginInfo(AboutIndex)`) and frees the
  images (or `DeleteObject` the bitmap before Delphi 11). Swallow every failure.
- Read the version from the package's own version resource (`PackageVersion` in
  the template) rather than writing it again in code: the convention check keeps
  the `.dproj` version equal to `version.txt`.
