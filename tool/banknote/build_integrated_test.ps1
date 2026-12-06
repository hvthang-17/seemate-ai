param(
    [string]$JavaHome = $env:JAVA_HOME,
    [string]$Python = 'python',
    [string]$LanHost,
    [uri]$HttpsEndpoint
)

# Internal evaluation only: model/runtime redistribution remains unresolved.
$ErrorActionPreference = 'Stop'
if ($LanHost -and $HttpsEndpoint) {
    throw 'Choose either -LanHost or -HttpsEndpoint.'
}
if ($HttpsEndpoint -and (
    -not $HttpsEndpoint.IsAbsoluteUri -or $HttpsEndpoint.Scheme -ne 'https' -or
    -not $HttpsEndpoint.Host -or $HttpsEndpoint.AbsolutePath -cne '/v1/detect' -or
    $HttpsEndpoint.UserInfo -or $HttpsEndpoint.Query -or $HttpsEndpoint.Fragment
)) {
    throw 'Expected an HTTPS URL ending in /v1/detect, without credentials, query or fragment.'
}
$repoRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
$modelsRoot = Join-Path $repoRoot '.dart_tool'
$banknote = Join-Path $modelsRoot 'seemate-banknote/model'
$objects = Join-Path $modelsRoot 'seemate-n2/model'
$voice = Join-Path $modelsRoot 'seemate-zipformer/model'
$sherpa = Join-Path $modelsRoot 'seemate-zipformer/maven/com/k2fsa/sherpa-onnx/2.0.1/sherpa-onnx-2.0.1.aar'
$runtimeRoot = Join-Path $modelsRoot 'seemate-banknote/runtime-audit'
$ortSdk = Join-Path $runtimeRoot 'onnxruntime-android-1.28.2.zip'
$sharedOrt = Join-Path $runtimeRoot 'onnxruntime-shared-java.aar'
$noticeRoot = Join-Path $modelsRoot 'seemate-banknote/python/onnxruntime'
$license = Join-Path $noticeRoot 'LICENSE'
$notices = Join-Path $noticeRoot 'ThirdPartyNotices.txt'
foreach ($required in @(
    (Join-Path $banknote 'best.onnx'),
    (Join-Path $objects 'efficientdet_lite0.tflite'),
    (Join-Path $voice 'zipformer-vi-30m-int8.zip'),
    $sherpa, $ortSdk, $license, $notices
)) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Missing evaluation input: $required. See docs/evaluation/banknote/."
    }
}
if (-not $JavaHome) {
    $jdkCandidates = @(Get-ChildItem 'C:/Program Files/Java' -Directory -ErrorAction SilentlyContinue |
        Where-Object Name -Like 'jdk-21*' | Sort-Object Name -Descending)
    if ($jdkCandidates.Count) { $JavaHome = $jdkCandidates[0].FullName }
}
if (-not $JavaHome -or -not (Test-Path -LiteralPath (Join-Path $JavaHome 'bin/java.exe'))) {
    throw 'Set JAVA_HOME to JDK 17/21 or pass -JavaHome.'
}
$env:JAVA_HOME = $JavaHome
Push-Location $repoRoot
try {
    & $Python (Join-Path $PSScriptRoot 'prepare_shared_runtime.py') `
        --ort-aar $ortSdk --sherpa-aar $sherpa --output $sharedOrt `
        --license $license --notices $notices
    if ($LASTEXITCODE -ne 0) { throw 'Shared runtime verification failed' }
    $banknoteHash = (Get-FileHash -LiteralPath (Join-Path $banknote 'best.onnx') -Algorithm SHA256).Hash
    if ($banknoteHash -ne 'D1783669C864C1B2E93CB75EE261C0CD53BDBE7BE0530F156BC142C78C7802A9') {
        throw 'Banknote model does not match audited artifact'
    }
    $onlineArgs = @()
    $values = @()
    if ($LanHost) {
        $endpoint = "http://${LanHost}:8787/v1/detect"
        $values = @("SEEMATE_ONLINE_DETECT_URL=$endpoint", "SEEMATE_ONLINE_LAN_HOST=$LanHost")
        $onlineArgs += "-PseemateLanHost=$LanHost"
    } elseif ($HttpsEndpoint) {
        $values = @("SEEMATE_ONLINE_DETECT_URL=$($HttpsEndpoint.AbsoluteUri)")
        $onlineArgs += "-PseemateHttpsEndpoint=$($HttpsEndpoint.AbsoluteUri)"
    }
    if ($values.Count) {
        $encoded = ($values | ForEach-Object {
            [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($_))
        }) -join ','
        $onlineArgs += "-Pdart-defines=$encoded"
    }
    Push-Location (Join-Path $repoRoot 'android')
    try {
        & .\gradlew.bat :app:assembleRelease `
            "-Ptarget=$(Join-Path $repoRoot 'lib/main_staging.dart')" `
            '-PseemateBanknoteIntegratedTest=true' `
            "-PseemateModelDir=$objects" "-PseemateBanknoteModelDir=$banknote" `
            "-PseemateZipformerModelDir=$voice" "-PseemateSherpaAar=$sherpa" `
            "-PseemateSharedOrtAar=$sharedOrt" @onlineArgs
        if ($LASTEXITCODE -ne 0) { throw 'Integrated evaluation APK build failed' }
    } finally { Pop-Location }
    $apkDirectory = Join-Path $repoRoot 'build/app/outputs/apk/release'
    $apkName = if ($LanHost) { 'seemate-online-lan.apk' }
        elseif ($HttpsEndpoint) { 'seemate-online-https.apk' }
        else { 'seemate-banknote-internal.apk' }
    $outputApk = Join-Path $apkDirectory $apkName
    Copy-Item -LiteralPath (Join-Path $apkDirectory 'app-release.apk') -Destination $outputApk -Force
    Write-Output "Internal evaluation APK: $outputApk"
    Get-FileHash -LiteralPath $outputApk -Algorithm SHA256
} finally { Pop-Location }
