[CmdletBinding(DefaultParameterSetName = 'List')]
param(
    # The shared zipfile registry, for example \\server\share\acme-registry.zip.
    [Parameter(Mandatory)][string]$RegistryZip,
    # A product's tmsbuild.yaml with "url:" and "vcs protocol:" already added, as
    # Build-TMSRegistry.ps1 leaves it in Output\TMS\Registry\staging\<product id>\tmsbuild.yaml.
    [Parameter(ParameterSetName = 'Add', Mandatory)][string]$Definition,
    # A product id to take out of the registry.
    [Parameter(ParameterSetName = 'Remove', Mandatory)][string]$Remove
)

# Lists, adds, replaces or removes one product of a TMS Smart Setup zipfile registry
# that lists several products. The zip holds one <product id>/tmsbuild.yaml entry per
# product (forward slashes); Smart Setup reads every entry, and one entry it cannot
# load fails the whole server, so a definition is checked before it goes in. Use it to
# look after a shared registry by hand, or to merge the staged definition of a project
# whose registry script copies a one-product zip instead of merging (which would drop
# the other products). The zip is rewritten through a temporary copy, so a failure
# leaves it as it was. Compatible with Windows PowerShell 5.1.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$RegistryZip = [IO.Path]::GetFullPath($RegistryZip)

function Get-RegistryEntries([string]$Path) {
    $entries = @()
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $entries }
    $archive = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        foreach ($entry in $archive.Entries) {
            $reader = New-Object IO.StreamReader($entry.Open())
            try { $text = $reader.ReadToEnd() } finally { $reader.Dispose() }
            $url = if ($text -match '(?m)^\s+url:\s*(\S+)\s*$') { $Matches[1] } else { '' }
            $entries += [pscustomobject]@{ Entry = $entry.FullName; Product = ($entry.FullName -split '[/\\]')[0]; Url = $url }
        }
    } finally {
        $archive.Dispose()
    }
    $entries
}

function Update-Registry([string]$Path, [scriptblock]$Change) {
    # Applies $Change to a temporary copy opened for update, then replaces the zip.
    # Update mode also creates a missing zip, and unlike Create mode it lets $Change
    # read the entries.
    $temporary = "$Path.tmp"
    if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force }
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        Copy-Item -LiteralPath $Path -Destination $temporary
    } else {
        $null = New-Item -ItemType Directory -Path (Split-Path -Parent $Path) -Force
    }
    $archive = [IO.Compression.ZipFile]::Open($temporary, [IO.Compression.ZipArchiveMode]::Update)
    try { & $Change $archive } finally { $archive.Dispose() }
    Move-Item -LiteralPath $temporary -Destination $Path -Force
}

function Remove-ProductEntries($Archive, [string]$Product) {
    # Entry names compare without case, as Smart Setup ids do; an entry named with a
    # backslash (Compress-Archive under Windows PowerShell 5.1) goes too.
    $prefixes = "$Product/", "$Product\"
    foreach ($entry in @($Archive.Entries | Where-Object {
                $name = $_.FullName
                @($prefixes | Where-Object { $name.StartsWith($_, [StringComparison]::OrdinalIgnoreCase) }).Count -gt 0 })) {
        $entry.Delete()
    }
}

switch ($PSCmdlet.ParameterSetName) {
    'Add' {
        $text = [IO.File]::ReadAllText([IO.Path]::GetFullPath($Definition))
        if ($text -notmatch '(?ms)^application:\s*$.*?^\s+id:\s*(\S+)\s*$') { throw "$Definition has no application id." }
        $product = $Matches[1]
        if ($product -notmatch '^[A-Za-z0-9_.-]+$') { throw "Invalid product id: $product" }
        if ($text -notmatch '(?m)^\s+url:\s*\S+') {
            throw "$Definition has no url: use the definition Build-TMSRegistry.ps1 staged, not the repository's tmsbuild.yaml."
        }
        if ($text -match '(?m)^\s+url:\s*[A-Za-z]:\\') {
            throw "$Definition has a url with backslashes: write the local path with forward slashes (X:/.../<id>.git)."
        }
        # Smart Setup 3.5 stops on this key, and one such entry fails the whole server.
        if ($text -match '(?m)^\s+homepage:') { throw "$Definition sets homepage, which Smart Setup 3.5 rejects: remove it first." }
        # git is the default protocol; Build-TMSRegistry.ps1 writes it for clarity.
        if ($text -notmatch '(?m)^\s+vcs protocol:') { Write-Warning "$Definition has no vcs protocol line: Smart Setup takes git." }
        $replaced = @(Get-RegistryEntries $RegistryZip | Where-Object { $_.Product -eq $product }).Count -gt 0
        Update-Registry $RegistryZip {
            param($archive)
            Remove-ProductEntries $archive $product
            $entry = $archive.CreateEntry("$product/tmsbuild.yaml")
            $writer = New-Object IO.StreamWriter($entry.Open(), (New-Object Text.UTF8Encoding($false)))
            try { $writer.Write($text) } finally { $writer.Dispose() }
        }
        $verb = if ($replaced) { 'replaced' } else { 'added' }
        Write-Host "$product $verb in $RegistryZip"
    }
    'Remove' {
        if (@(Get-RegistryEntries $RegistryZip | Where-Object { $_.Product -eq $Remove }).Count -eq 0) {
            throw "$Remove is not in $RegistryZip"
        }
        Update-Registry $RegistryZip { param($archive) Remove-ProductEntries $archive $Remove }
        Write-Host "$Remove removed from $RegistryZip"
    }
}

$entries = @(Get-RegistryEntries $RegistryZip)
if ($entries.Count -eq 0) { Write-Host "$RegistryZip lists no product." }
foreach ($item in $entries) { Write-Host ("{0,-28} {1}" -f $item.Product, $item.Url) }
