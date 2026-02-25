# Post-build: copy onnxruntime.dll to Release/Debug dirs
$ortSource = "$env:TEMP\onnxruntime123\onnxruntime-win-x64-1.23.0\lib\onnxruntime.dll"
$releaseDir = "$PSScriptRoot\..\build\windows\x64\runner\Release"
$debugDir = "$PSScriptRoot\..\build\windows\x64\runner\Debug"

foreach ($dir in @($releaseDir, $debugDir)) {
    if (Test-Path $dir) {
        Copy-Item $ortSource -Destination "$dir\onnxruntime.dll" -Force
        Write-Host "✅ onnxruntime.dll -> $dir"
    }
}
