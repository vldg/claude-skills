unit {{RegistrationUnit}};

// Registration unit of the design package: the palette, and the product's entry on the
// IDE splash screen and in Help > About. Rename the file to {{RegistrationUnit}}.pas and
// replace every placeholder in double braces. The images come from {{RegistrationUnit}}.dcr, written by
// Scripts/Build-ComponentIcons.ps1 (resource names: the component class in upper case).

interface

procedure Register;

implementation

{$R *.dcr}

uses
  Winapi.Windows, System.Classes, System.SysUtils, Vcl.Graphics, Vcl.Imaging.pngimage,
  ToolsAPI, DesignIntf,
  {{RuntimeUnit}};

const
  ProductTitle = '{{Name}}';
  ProductLicense = '{{License}}';
  ProductDescription = '{{Description}}' + sLineBreak + sLineBreak +
    'Copyright (c) {{Year}} {{Copyright}}.';
  // The 24-pixel palette bitmap and its PNG sizes, from {{RegistrationUnit}}.rc.
  ProductResource = '{{COMPONENTCLASS}}';

var
  AboutIndex: Integer = -1;
  // The images the splash screen and About box show, kept until the package unloads
  // whether the IDE copies them or not.
{$IF CompilerVersion >= 35}
  ProductImages: TGraphicArray;
{$ELSE}
  ProductBitmap: HBITMAP;
{$IFEND}

procedure Register;
begin
  RegisterComponents('{{PalettePage}}', [{{ComponentClass}}]);
end;

// Major.minor.release from the package's version information, which the convention
// check keeps equal to version.txt: the version is written once, not again in code.
function PackageVersion: string;
var
  FileName: string;
  Size, Handle: DWORD;
  Data: TBytes;
  Info: PVSFixedFileInfo;
  InfoSize: UINT;
begin
  Result := '';
  FileName := GetModuleName(HInstance);
  Size := GetFileVersionInfoSize(PChar(FileName), Handle);
  if Size = 0 then Exit;
  SetLength(Data, Size);
  if GetFileVersionInfo(PChar(FileName), 0, Size, Pointer(Data)) and
    VerQueryValue(Pointer(Data), '\', Pointer(Info), InfoSize) and (InfoSize >= SizeOf(Info^)) then
    Result := Format('%d.%d.%d', [HiWord(Info.dwFileVersionMS), LoWord(Info.dwFileVersionMS),
      HiWord(Info.dwFileVersionLS)]);
end;

{$IF CompilerVersion >= 35}
function LoadPng(const Name: string): TGraphic;
var Png: TPngImage;
begin
  Png := TPngImage.Create;
  try
    Png.LoadFromResourceName(HInstance, Name);
  except
    Png.Free;
    raise;
  end;
  Result := Png;
end;
{$IFEND}

// Shows the package on the IDE splash screen while the IDE starts (SplashScreenServices
// exists only then) and among the installed products of the About box.
procedure RegisterProductInfo;
var AboutServices: IOTAAboutBoxServices; Title: string;
begin
  try
    Title := Trim(ProductTitle + ' ' + PackageVersion);
{$IF CompilerVersion >= 35}
    // Delphi 11 and later pick among sizes for high DPI screens: 24 pixels at 100 %.
    ProductImages := [LoadPng(ProductResource + '_PNG'), LoadPng(ProductResource + '32_PNG'),
      LoadPng(ProductResource + '128_PNG')];
    if Assigned(SplashScreenServices) then
      SplashScreenServices.AddPluginBitmap(Title, ProductImages);
    if Supports(BorlandIDEServices, IOTAAboutBoxServices, AboutServices) then
      AboutIndex := AboutServices.AddPluginInfo(Title, ProductDescription, ProductImages, False, ProductLicense);
{$ELSE}
    // A 24 x 24 bitmap whose lower-left pixel gives the transparent color.
    ProductBitmap := LoadBitmap(HInstance, ProductResource);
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

procedure UnregisterProductInfo;
var AboutServices: IOTAAboutBoxServices;
{$IF CompilerVersion >= 35}
  Image: TGraphic;
{$IFEND}
begin
  if (AboutIndex >= 0) and Supports(BorlandIDEServices, IOTAAboutBoxServices, AboutServices) then
    AboutServices.RemovePluginInfo(AboutIndex);
  AboutIndex := -1;
{$IF CompilerVersion >= 35}
  for Image in ProductImages do Image.Free;
  ProductImages := nil;
{$ELSE}
  if ProductBitmap <> 0 then DeleteObject(ProductBitmap);
  ProductBitmap := 0;
{$IFEND}
end;

initialization
  RegisterProductInfo;

finalization
  UnregisterProductInfo;

end.
