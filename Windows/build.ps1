$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot)
$stage = Join-Path $env:TEMP ("Snowlit-" + [guid]::NewGuid())
New-Item -Type Directory -Path $stage, "$stage\Music", "$stage\Art", "$stage\effects" | Out-Null
New-Item -Type Directory -Force dist | Out-Null
$csc = "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe"
& $csc /nologo /target:winexe /platform:anycpu /optimize+ /codepage:65001 /win32icon:Windows\Snowlit.ico "/out:$stage\Snowlit.exe" /r:System.Windows.Forms.dll /r:System.Drawing.dll Windows\Snowlit.cs Windows\Overlay.cs
if ($LASTEXITCODE) { throw "Compilation failed" }
Copy-Item Windows\Snowlit.ico,assets\screensaver_bg.jpg,NOTICE.md $stage
Copy-Item LICENSE "$stage\LICENSE.txt"
Copy-Item Windows\Art\*.png "$stage\Art"
Copy-Item assets\music\*.mp3 "$stage\Music"
Copy-Item assets\effects\*.wav "$stage\effects"
Compress-Archive "$stage\*" dist\Snowlit-1.7.1-Windows.zip -Force
$nsis = "${env:ProgramFiles(x86)}\NSIS\makensis.exe"
if (!(Test-Path $nsis)) { $nsis = 'makensis.exe' }
& $nsis /V2 /INPUTCHARSET UTF8 "/DStage=$stage" "/DOutput=$PWD\dist\Snowlit-1.7.1-Windows-Setup.exe" Windows\setup.nsi
if ($LASTEXITCODE) { throw "Installer failed" }
