param([Parameter(Mandatory)] [string]$Sdk)
$ErrorActionPreference = 'Stop'
$stage = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))
Copy-Item "$Sdk/lib/net462/Microsoft.Web.WebView2.Core.dll","$Sdk/lib/net462/Microsoft.Web.WebView2.WinForms.dll","$Sdk/runtimes/win-x64/native/WebView2Loader.dll","$Sdk/LICENSE.txt","$Sdk/NOTICE.txt" -Destination $stage
& "$env:windir/Microsoft.NET/Framework64/v4.0.30319/csc.exe" /nologo /target:winexe /platform:x64 "/out:$stage\BrokerHost.exe" "/reference:$stage\Microsoft.Web.WebView2.Core.dll" "/reference:$stage\Microsoft.Web.WebView2.WinForms.dll" "$PSScriptRoot\BrokerHost.cs.txt"
if ($LASTEXITCODE) { throw "Compilation failed" }
Compress-Archive "$stage\*" "$PSScriptRoot/assets/broker-win64.zip" -Force
