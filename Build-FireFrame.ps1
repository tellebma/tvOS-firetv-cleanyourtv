param(
    [Parameter(Mandatory)] [string]$Source,
    [Parameter(Mandatory)] [string]$PlatformJar,
    [Parameter(Mandatory)] [string]$BuildTools,
    [Parameter(Mandatory)] [string]$Jdk,
    [Parameter(Mandatory)] [string]$Keystore
)

$ErrorActionPreference = 'Stop'
if (-not $env:FIREFRAME_KEYSTORE_PASS) {
    throw 'Set FIREFRAME_KEYSTORE_PASS before building.'
}

$Source = (Resolve-Path -LiteralPath $Source).Path
$PlatformJar = (Resolve-Path -LiteralPath $PlatformJar).Path
$BuildTools = (Resolve-Path -LiteralPath $BuildTools).Path
$Jdk = (Resolve-Path -LiteralPath $Jdk).Path
$Keystore = [IO.Path]::GetFullPath($Keystore, (Get-Location).Path)
$root = New-Item -ItemType Directory -Force -Path (Join-Path $PSScriptRoot '.local')
$out = New-Item -ItemType Directory -Path (Join-Path $root ([guid]::NewGuid().ToString()))
$classes = New-Item -ItemType Directory -Path (Join-Path $out 'classes')
$dex = New-Item -ItemType Directory -Path (Join-Path $out 'dex')
$app = Join-Path $Source 'app'
$apk = Join-Path $out 'fireframe-paysages.apk'

function Invoke-BuildTool([string]$Tool, [string[]]$Arguments) {
    & $Tool @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Build tool failed: $Tool (exit $LASTEXITCODE)" }
}

$java = Join-Path $Jdk 'bin\java.exe'
$aapt2 = Join-Path $BuildTools 'aapt2.exe'
$resources = Join-Path $out 'resources.zip'
$unsigned = Join-Path $out 'unsigned.apk'
$aligned = Join-Path $out 'aligned.apk'
$sources = @(Get-ChildItem -LiteralPath (Join-Path $app 'src') -Recurse -Filter '*.java' -File | Select-Object -ExpandProperty FullName)
$stubs = Join-Path $BuildTools 'core-lambda-stubs.jar'
$signer = Join-Path $BuildTools 'lib\apksigner.jar'

Invoke-BuildTool $aapt2 @('compile', '--dir', (Join-Path $app 'res'), '-o', $resources)
Invoke-BuildTool $aapt2 @('link', '-o', $unsigned, '-I', $PlatformJar, '--manifest', (Join-Path $app 'AndroidManifest.xml'), '-A', (Join-Path $app 'assets'), $resources)
# Windows aapt2 uses backslashes below assets/. Android looks up ZIP entries with forward slashes.
$archive = [IO.Compression.ZipFile]::Open($unsigned, [IO.Compression.ZipArchiveMode]::Update)
try {
    foreach ($entry in @($archive.Entries | Where-Object { $_.FullName.Contains('\') })) {
        $normalized = $archive.CreateEntry($entry.FullName.Replace('\', '/'))
        $sourceStream = $entry.Open()
        $destinationStream = $normalized.Open()
        try { $sourceStream.CopyTo($destinationStream) }
        finally {
            $destinationStream.Dispose()
            $sourceStream.Dispose()
        }
        $entry.Delete()
    }
} finally { $archive.Dispose() }
Invoke-BuildTool (Join-Path $Jdk 'bin\javac.exe') (@('-nowarn', '-encoding', 'UTF-8', '-source', '8', '-target', '8', '-bootclasspath', "$PlatformJar;$stubs", '-d', $classes.FullName) + $sources)
$classFiles = @(Get-ChildItem -LiteralPath $classes -Recurse -Filter '*.class' -File | Select-Object -ExpandProperty FullName)
Invoke-BuildTool $java (@('-cp', (Join-Path $BuildTools 'lib\d8.jar'), 'com.android.tools.r8.D8', '--release', '--min-api', '22', '--lib', $PlatformJar, '--output', $dex.FullName) + $classFiles)
Invoke-BuildTool (Join-Path $Jdk 'bin\jar.exe') @('uf', $unsigned, '-C', $dex.FullName, 'classes.dex')
Invoke-BuildTool (Join-Path $BuildTools 'zipalign.exe') @('-f', '4', $unsigned, $aligned)

if (-not (Test-Path -LiteralPath $Keystore)) {
    Invoke-BuildTool (Join-Path $Jdk 'bin\keytool.exe') @('-genkeypair', '-keystore', $Keystore, '-storepass:env', 'FIREFRAME_KEYSTORE_PASS', '-keypass:env', 'FIREFRAME_KEYSTORE_PASS', '-alias', 'fireframe-paysages', '-keyalg', 'RSA', '-keysize', '2048', '-validity', '10000', '-dname', 'CN=FireFrame Paysages')
}
Invoke-BuildTool $java @('-jar', $signer, 'sign', '--ks', $Keystore, '--ks-pass', 'env:FIREFRAME_KEYSTORE_PASS', '--out', $apk, $aligned)
Invoke-BuildTool $java @('-jar', $signer, 'verify', $apk)
Write-Output $apk
