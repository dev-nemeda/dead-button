# OPTIONAL: only FIRST upload, if no upload key is registered yet.
[CmdletBinding()]
param([string]$Keystore, [string]$Alias)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'Sign-Common.ps1')
try {
    if (-not $Keystore -or -not $Alias) { Stop-Signing 'Verwendung: .\signing\create-upload-key.ps1 -Keystore C:\Privat\NEUER-upload-key.p12 -Alias ALIAS' }
    $Keytool = Find-JdkTool 'keytool'
    $JavaEnglish = @('-J-Duser.language=en', '-J-Duser.country=US')
    $PackageRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
    Assert-NoLinks $PSScriptRoot
    $Candidate = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Keystore)
    $Parent = [IO.Path]::GetDirectoryName($Candidate)
    if (-not (Test-Path -LiteralPath $Parent -PathType Container)) { Stop-Signing 'Der private Zielordner muss bereits existieren.' }
    Assert-NoLinks $Parent
    $Target = Join-Path (Get-Item -LiteralPath $Parent -Force).FullName ([IO.Path]::GetFileName($Candidate))
    Assert-External $Target $PackageRoot
    Assert-NotDebug $Target $Alias
    if ((Test-Path -LiteralPath $Target) -or (Get-Item -LiteralPath $Target -Force -ErrorAction SilentlyContinue)) {
        Stop-Signing 'Ziel existiert bereits; vorhandene Schluessel werden niemals ueberschrieben.'
    }
    Write-Host 'NUR ERSTER UPLOAD: Bestehende Apps brauchen den registrierten Upload-Key, keinen neuen Key.'
    Write-Host 'Passwort und Zertifikat-Inhaberdaten jetzt direkt in keytool eingeben; sicher separat sichern.'
    & $Keytool @JavaEnglish -genkeypair -v -keystore $Target -alias $Alias -storetype PKCS12 -keyalg RSA -keysize 3072 -validity 10000
    if ($LASTEXITCODE -ne 0) { Stop-Signing 'Schluesselerstellung fehlgeschlagen. Ziel kontrollieren, bevor erneut gestartet wird.' }
    Write-Host "Neuer Upload-Key: $Target"
    Write-Host 'Keystore, Alias und Passwort privat und getrennt sichern. Unter Windows den Ordnerzugriff auf das eigene Benutzerkonto beschraenken.'
    Write-Host 'Erst danach sign-upload.ps1 mit diesem Pfad ausfuehren.'
}
catch { Write-Error $_ -ErrorAction Continue; exit 1 }
