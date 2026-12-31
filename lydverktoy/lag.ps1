# Lager lydfilene i ../lyd. Bruk: .\lag.ps1            alt
#                                .\lag.ps1 kanon panser  bare disse
# Krever bare Windows. Filen er uten norske bokstaver fordi Windows PowerShell 5.1 kan lese dem feil.
[CmdletBinding(PositionalBinding = $false)]
param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Bare, [string]$Ut = '')
$ErrorActionPreference = 'Stop'
if (-not $Ut) { $Ut = Join-Path $PSScriptRoot '..\lyd' }
$kode = 'using System; using System.IO; using System.Linq; using System.Collections.Generic; using System.Globalization; using System.Threading.Tasks;' + "`n"
$kode += (('Lyd', 'Effekter', 'Musikk', 'Lag') | ForEach-Object { [IO.File]::ReadAllText("$PSScriptRoot\$_.cs") -replace '(?m)^using [\w.]+;\s*$', '' }) -join "`n"
Add-Type -TypeDefinition $kode -ReferencedAssemblies System.Core, System.Drawing
$Ut = (New-Item -ItemType Directory -Force $Ut).FullName
$tmp = (New-Item -ItemType Directory -Force (Join-Path ([IO.Path]::GetTempPath()) "emperor-lyd-$PID")).FullName
$valg = @($Bare | Where-Object { $_ })
[Lag]::Alt($Ut, $tmp, [string[]]$valg)

# Musikken pakkes som MP3 med koderen i Windows
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder, Windows.Media, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media, ContentType = WindowsRuntime]
$metoder = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
function Wait-Result($op, $type) {
	$t = ($metoder | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0].MakeGenericMethod($type).Invoke($null, @($op))
	$t.Wait(); $t.Result
}
function Wait-Progress($op) {
	$t = ($metoder | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' })[0].MakeGenericMethod([double]).Invoke($null, @($op))
	$t.Wait()
}
foreach ($w in Get-ChildItem $tmp -Filter *.wav) {
	$inn = Wait-Result ([Windows.Storage.StorageFile]::GetFileFromPathAsync($w.FullName)) ([Windows.Storage.StorageFile])
	$mappe = Wait-Result ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync($tmp)) ([Windows.Storage.StorageFolder])
	$fil = Wait-Result ($mappe.CreateFileAsync($w.BaseName + '.mp3', [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
	$p = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp3([Windows.Media.MediaProperties.AudioEncodingQuality]::High)
	$k = Wait-Result ([Windows.Media.Transcoding.MediaTranscoder]::new().PrepareFileTranscodeAsync($inn, $fil, $p)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
	if (-not $k.CanTranscode) { throw "MP3: $($k.FailureReason)" }
	Wait-Progress $k.TranscodeAsync()
	Copy-Item "$tmp\$($w.BaseName).mp3" $Ut -Force
}
Remove-Item $tmp -Recurse -Force
"Ferdig: $Ut"
