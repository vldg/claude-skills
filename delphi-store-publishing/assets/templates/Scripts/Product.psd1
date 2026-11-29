# Product settings of the store scripts (TMS Smart Setup, DPM, GetIt). Everything
# product-specific lives here: BuildTools.ps1 and the Build-*.ps1 scripts are the same
# from one product to the next. The product ids and the version are not repeated here:
# they come from version.txt (Smart Setup id and version) and the .dspec (DPM id).
# Replace every placeholder in double braces; the scripts refuse to run while one remains.
@{
    # --- Store listings (GetIt JSON; the convention check compares License with
    # tmsbuild.yaml and the .dspec) ---------------------------------------------------
    Description = '{{Description}}'
    Vendor      = '{{Vendor}}'
    VendorUrl   = '{{VendorUrl}}'
    ProjectUrl  = '{{ProjectUrl}}'
    # The license as tmsbuild.yaml and the .dspec write it: an SPDX id, or your own name.
    License     = '{{License}}'
    LicenseFile = 'LICENSE'

    # --- Packages ------------------------------------------------------------------
    SourceFolder     = 'Source'
    RuntimePackage   = '{{RuntimePackage}}'
    # '' for a library without design-time package (no palette, nothing to install).
    DesignPackage    = '{{DesignPackage}}'
    # tmsbuild.yaml frameworks: rtl, vcl or fmx for the runtime package; vcl or fmx
    # for the design package.
    RuntimeFramework = 'rtl'
    DesignFramework  = 'vcl'
    # Folder of each release under Package\: {Package} is the package version (270,
    # 280, 290, 370), {Delphi} the release (10.4, 11, 12, 13). Package\370, or
    # 'D{Package}_Delphi{Delphi}' for Package\D370_Delphi13.
    PackageFolder    = '{Package}'
    # 'Pinned': {$LIBSUFFIX '370'} and <DllSuffix>370</DllSuffix>.
    # 'Auto': {$LIBSUFFIX AUTO} and <DllSuffix>$(Auto)</DllSuffix> from Delphi 11;
    # a Delphi 10.4 folder stays pinned.
    LibSuffix        = 'Pinned'

    # The releases that have a package folder, oldest first, and the platforms of the
    # runtime package (Win32, Win64, OSX64, OSXARM64, Linux64).
    DelphiVersions = @('13')
    Platforms      = @('Win32', 'Win64')
    # Platforms left out of tmsbuild.yaml: Smart Setup 3.5 rewrites the .dpk clauses
    # without their {$IFDEF}, so a package that needs one for a platform cannot be
    # built there by Smart Setup (DPM and the IDE still can).
    TmsExcludedPlatforms = @()

    # A sample of the units each build must produce as .dcu (runtime package), and the
    # design package's units (checked for Win32).
    RuntimeUnits = @('{{RuntimeUnit}}')
    DesignUnits  = @('{{DesignUnit}}')
    # Units the runtime package leaves out on a platform, checked absent there:
    # @{ Linux64 = @('MyUnit.WindowsOnly') }
    UnitsNotOn   = @{}

    # Version constants of the sources that must equal version.txt (X.Y.Z), for
    # example a version sent in a User-Agent:
    # @(@{ File = 'Source\MyProduct.Client.pas'; Pattern = "cMyProductVersion\s*=\s*'([^']*)'" })
    VersionConstants = @()

    # Unit scopes of the dcc builds (Build-Packages.ps1).
    UnitScopes = 'System;Xml;Data;Datasnap;Web;Soap;Winapi;Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell'

    # --- Icons (Build-ComponentIcons.ps1) --------------------------------------------
    # The unit that registers the components; its .rc and .dcr sit beside it.
    RegistrationUnit = '{{RegistrationUnit}}'
    # One palette icon per registered component: a monogram of Text on IconColor.
    Components  = @(
        @{ Class = '{{ComponentClass}}'; Text = '{{IconText}}' }
    )
    IconColor   = '#2F6DB5'
    # The 128-pixel image of the DPM icon and the GetIt image.
    ProductIcon = 'Resources\ComponentIcons\png\{{IconName}}-128.png'

    # --- GetIt (local packages need RAD Studio 11 or later) ----------------------------
    GetItDelphiVersions = @('13')
    GetItContent = @('Source/', 'Package/', 'Resources/ComponentIcons/png', 'LICENSE', 'README.md', 'version.txt')

    # --- Distribution --------------------------------------------------------------------
    # The Smart Setup zipfile registry (tms server-add <name> ...) and the DPM folder
    # source name given to consumers.
    RegistryName  = '{{RegistryName}}'
    DpmSourceName = '{{RegistryName}}'
}
