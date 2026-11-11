# Shared helpers for Windows PowerShell 5.1+; contains no credentials.
function Stop-Signing([string]$Message) { throw $Message }
function Find-JdkTool([string]$Name) {
    $Tool = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $Tool) { Stop-Signing "Werkzeug $Name fehlt. Ein vollstaendiges JDK 21 installieren und dessen bin-Ordner in PATH aufnehmen." }
    return $Tool.Source
}
function Assert-NoLinks([string]$Path) {
    $Item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    while ($null -ne $Item) {
        if (($Item.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
            Stop-Signing "Symbolische Links/Junctions sind fuer Paket und Keystore nicht erlaubt: $($Item.FullName). Einen direkten privaten Pfad verwenden."
        }
        if ($Item -is [IO.FileInfo]) { $Item = $Item.Directory } else { $Item = $Item.Parent }
    }
}
function Assert-External([string]$Path, [string]$PackageRoot) {
    $Root = $PackageRoot.TrimEnd([IO.Path]::DirectorySeparatorChar, [IO.Path]::AltDirectorySeparatorChar)
    $Prefix = $Root + [IO.Path]::DirectorySeparatorChar
    if ($Path.Equals($Root, [StringComparison]::OrdinalIgnoreCase) -or $Path.StartsWith($Prefix, [StringComparison]::OrdinalIgnoreCase)) {
        Stop-Signing 'Der Keystore muss ausserhalb des gesamten entpackten Pakets liegen.'
    }
}
function Assert-NotDebug([string]$Path, [string]$Alias) {
    if ([IO.Path]::GetFileName($Path) -ieq 'debug.keystore' -or $Alias -ieq 'androiddebugkey') {
        Stop-Signing 'Debug-Keystores und der Alias androiddebugkey sind verboten.'
    }
    if ([string]::IsNullOrWhiteSpace($Alias)) { Stop-Signing 'Der Schluessel-Alias darf nicht leer sein.' }
}
function Get-CertificateFingerprint([string]$Text) {
    $Match = [regex]::Match($Text, '(?m)^\s*SHA256:\s*([0-9A-Fa-f:]+)\s*$')
    if (-not $Match.Success) { Stop-Signing 'Oeffentlicher SHA-256-Zertifikat-Fingerabdruck fehlt.' }
    return $Match.Groups[1].Value.ToUpperInvariant()
}
function Copy-NewFile([string]$Source, [string]$Destination) {
    # File.Copy with overwrite=false also refuses existing output files.
    [IO.File]::Copy($Source, $Destination, $false)
}
