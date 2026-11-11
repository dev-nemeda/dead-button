# Run manually: & .\signing\sign-upload.ps1 -Keystore C:\Private\upload.p12 -Alias upload
[CmdletBinding()]
param([string]$Keystore, [string]$Alias)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'Sign-Common.ps1')
$TempDirectory = $null
try {
    if (-not $Keystore -or -not $Alias) { Stop-Signing 'Verwendung: .\signing\sign-upload.ps1 -Keystore C:\Privat\upload-key.p12 -Alias ALIAS' }
    $Keytool = Find-JdkTool 'keytool'
    $Jarsigner = Find-JdkTool 'jarsigner'
    $JavaEnglish = @('-J-Duser.language=en', '-J-Duser.country=US')
    $PackageRoot = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
    Assert-NoLinks $PSScriptRoot
    if (-not (Test-Path -LiteralPath $Keystore -PathType Leaf)) { Stop-Signing 'Keystore nicht gefunden.' }
    Assert-NoLinks $Keystore
    $KeyPath = (Get-Item -LiteralPath $Keystore -Force).FullName
    Assert-External $KeyPath $PackageRoot
    Assert-NotDebug $KeyPath $Alias
    $AppDirectory = Join-Path $PackageRoot 'app'
    Assert-NoLinks $AppDirectory
    $InputBundle = Join-Path $AppDirectory 'DEAD-BUTTON-1.1.0-UNSIGNED.aab'
    if (-not (Test-Path -LiteralPath $InputBundle -PathType Leaf)) { Stop-Signing 'Das originale UNSIGNED.aab fehlt.' }
    Assert-NoLinks $InputBundle
    $ExpectedHash = 'e454f8748cf8dcccdc75e1b4a264c4fd1708f80ae3360e35bb9f39428af54fd8'
    $ExpectedBytes = 51737202
    if ((Get-Item -LiteralPath $InputBundle).Length -ne $ExpectedBytes -or (Get-FileHash -LiteralPath $InputBundle -Algorithm SHA256).Hash -ine $ExpectedHash) {
        Stop-Signing 'Pruefsumme oder Groesse des unsignierten Original-Bundles stimmt nicht. Originalpaket erneut entpacken.'
    }
    $OutputNames = @('DEAD-BUTTON-1.1.0-UPLOAD.aab', 'UPLOAD-CERTIFICATE.pem', 'UPLOAD-CERTIFICATE.txt', 'SHA256-UPLOAD.txt', 'SIGNATURE-VERIFICATION.txt')
    foreach ($Name in $OutputNames) {
        $Destination = Join-Path $AppDirectory $Name
        if (Test-Path -LiteralPath $Destination) { Stop-Signing "Ausgabedatei existiert bereits: $Destination. Vorherige Ergebnisse an einen sicheren anderen Ort verschieben." }
        # Get-Item detects dangling symlinks as well on supported Windows versions.
        if (Get-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue) { Stop-Signing "Ausgabepfad existiert bereits: $Destination" }
    }
    $TempDirectory = Join-Path ([IO.Path]::GetTempPath()) ('dead-button-sign-' + [Guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory($TempDirectory)
    $Certificate = Join-Path $TempDirectory 'certificate.pem'
    $CertificateInfo = Join-Path $TempDirectory 'certificate.txt'
    $SignedBundle = Join-Path $TempDirectory 'signed.aab'
    $VerificationFile = Join-Path $TempDirectory 'verification.txt'
    Write-Host 'Passwoerter nur in den folgenden JDK-Abfragen eingeben, niemals als Argumente.'
    # Do not redirect these interactive commands or read/store their passwords.
    & $Keytool @JavaEnglish -exportcert -rfc -keystore $KeyPath -alias $Alias -file $Certificate
    if ($LASTEXITCODE -ne 0) { Stop-Signing 'Oeffentliches Zertifikat konnte nicht exportiert werden.' }
    $CertificateLines = @(& $Keytool @JavaEnglish -printcert -file $Certificate)
    if ($LASTEXITCODE -ne 0) { Stop-Signing 'Zertifikat konnte nicht gelesen werden.' }
    $CertificateText = $CertificateLines -join [Environment]::NewLine
    if ($CertificateText -match 'Android\s*Debug') { Stop-Signing 'Das Zertifikat traegt Android Debug im Namen. Keine Produktionssignierung mit Debug-Schluesseln.' }
    $Fingerprint = Get-CertificateFingerprint $CertificateText
    Set-Content -LiteralPath $CertificateInfo -Value $CertificateLines -Encoding UTF8
    Write-Host "Upload-Zertifikat SHA-256: $Fingerprint"
    Write-Host 'Diesen Fingerabdruck vor dem Upload mit dem Upload-Zertifikat in Play Console vergleichen.'
    # Default signature algorithm supports existing RSA and EC keys.
    & $Jarsigner @JavaEnglish -keystore $KeyPath -digestalg SHA-256 -signedjar $SignedBundle $InputBundle $Alias
    if ($LASTEXITCODE -ne 0) { Stop-Signing 'Signierung fehlgeschlagen.' }
    $VerificationLines = @(& $Jarsigner @JavaEnglish -verify -verbose -certs $SignedBundle)
    if ($LASTEXITCODE -ne 0) { Stop-Signing 'Signaturpruefung fehlgeschlagen.' }
    $VerificationText = $VerificationLines -join [Environment]::NewLine
    if ($VerificationText -notmatch '(?m)^jar verified\.\s*$' -or $VerificationText -match 'unsigned entries|unsigned entry|treated as unsigned|jar is unsigned|has expired|not yet valid') {
        Write-Host $VerificationText
        Stop-Signing 'Keine vollstaendige gueltige Signatur bestaetigt; kein Upload-Bundle ausgegeben.'
    }
    Set-Content -LiteralPath $VerificationFile -Value $VerificationLines -Encoding UTF8
    $SignedCertificateLines = @(& $Keytool @JavaEnglish -printcert -jarfile $SignedBundle)
    if ($LASTEXITCODE -ne 0) { Stop-Signing 'Signatur-Zertifikat fehlt.' }
    if ((Get-CertificateFingerprint ($SignedCertificateLines -join [Environment]::NewLine)) -cne $Fingerprint) {
        Stop-Signing 'Signatur-Zertifikat stimmt nicht mit dem gewaehlten Upload-Key ueberein.'
    }
    $Digest = (Get-FileHash -LiteralPath $SignedBundle -Algorithm SHA256).Hash.ToLowerInvariant()
    $Checksum = Join-Path $TempDirectory 'checksum.txt'
    Set-Content -LiteralPath $Checksum -Value "$Digest  DEAD-BUTTON-1.1.0-UPLOAD.aab" -Encoding ASCII
    Copy-NewFile $Certificate (Join-Path $AppDirectory 'UPLOAD-CERTIFICATE.pem')
    Copy-NewFile $CertificateInfo (Join-Path $AppDirectory 'UPLOAD-CERTIFICATE.txt')
    Copy-NewFile $VerificationFile (Join-Path $AppDirectory 'SIGNATURE-VERIFICATION.txt')
    Copy-NewFile $Checksum (Join-Path $AppDirectory 'SHA256-UPLOAD.txt')
    $OutputBundle = Join-Path $AppDirectory 'DEAD-BUTTON-1.1.0-UPLOAD.aab'
    Copy-NewFile $SignedBundle $OutputBundle
    Write-Host "Signatur bestaetigt. Upload-Datei: $OutputBundle"
    Write-Host "SHA-256: $Digest"
    Write-Host 'Nur die UPLOAD.aab in Play Console hochladen. Das AAB ist nicht direkt installierbar.'
}
catch { Write-Error $_ -ErrorAction Continue; exit 1 }
finally { if ($TempDirectory -and (Test-Path -LiteralPath $TempDirectory)) { Remove-Item -LiteralPath $TempDirectory -Recurse -Force } }
