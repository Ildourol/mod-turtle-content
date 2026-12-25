# Installe ou enleve les cartes de mod-turtle-content (maps, vmaps, mmaps) dans le dossier Data du serveur AzerothCore.
# Installs or removes the mod-turtle-content map data in the AzerothCore server Data folder.
# INSTALLER-CARTES.ps1 [-Data dossier] [-Annuler]      ASCII only: Windows PowerShell 5.1 reads this file as ANSI.
param([string]$Data, [switch]$Annuler, [switch]$SansPause)
$ErrorActionPreference = 'Stop'
$ici = Split-Path -Parent $MyInvocation.MyCommand.Path
$types = 'maps', 'vmaps', 'mmaps'
function Fin($texte, $code) {
    $c = 'Green'; if ($code) { $c = 'Red' }
    Write-Host ''; Write-Host $texte -ForegroundColor $c
    if (-not $SansPause) { Read-Host 'Entree pour fermer / Enter to close' | Out-Null }
    exit $code
}
try {
    if (-not $Data) {
        # Le module est souvent range dans le dossier du serveur : on cherche Data en remontant. / Look for Data in the parent folders.
        $p = $ici; $trouve = $null
        while (-not $trouve -and ($p = Split-Path -Parent $p)) {
            foreach ($c in "$p\Server\Data", "$p\Data") {
                if (-not $trouve -and -not (@($types + 'dbc') | Where-Object { -not (Test-Path -LiteralPath "$c\$_" -PathType Container) })) { $trouve = $c }
            }
        }
        if ($trouve) {
            Write-Host "Dossier trouve / Found : $trouve" -ForegroundColor Cyan
            $r = "$(Read-Host 'Tape OUI pour ce dossier, ou colle un autre dossier Data / Type YES, or paste another Data folder')".Trim()
            if ($r -in 'OUI', 'YES') { $Data = $trouve } else { $Data = $r }
        }
    }
    if (-not $Data -and -not $trouve) { $Data = Read-Host 'Dossier Data de ton serveur (celui qui contient maps, vmaps, mmaps) / Server Data folder' }
    $Data = $Data.Trim().Trim('"').TrimEnd('\')
    if (-not $Data) { Fin 'ERREUR : aucun dossier donne. Rien n''a ete modifie. / No folder given, nothing was changed.' 1 }
    foreach ($t in $types + 'dbc') {
        if (-not (Test-Path -LiteralPath "$Data\$t" -PathType Container)) { Fin "ERREUR : $Data ne contient pas le dossier $t. Rien n'a ete modifie. / Folder $t not found, nothing was changed." 1 }
    }
    $Data = (Resolve-Path -LiteralPath $Data).ProviderPath.TrimEnd('\')
    # Le serveur garde ses cartes ouvertes : il doit etre arrete.
    if (Get-Process worldserver -ErrorAction SilentlyContinue) {
        Write-Host 'Un worldserver est en marche. Ferme-le d''abord s''il utilise ce dossier. / A worldserver is running: stop it first if it uses this folder.' -ForegroundColor Yellow
        if (-not $SansPause -and (Read-Host 'Tape OUI si ce n''est pas ce serveur / Type YES if it is another server') -notin 'OUI', 'YES') { Fin 'Arrete. Rien n''a ete modifie. / Stopped, nothing was changed.' 1 }
    }

    if ($Annuler) {
        $s = Get-ChildItem -LiteralPath $Data -Directory | Where-Object { $_.Name -like 'sauvegarde-turtle-*' -and (Test-Path -LiteralPath "$($_.FullName)\ajoutes.txt") } | Sort-Object Name | Select-Object -Last 1
        if (-not $s) { Fin 'ERREUR : aucune sauvegarde trouvee. Rien n''a ete modifie. / No backup found, nothing was changed.' 1 }
        foreach ($t in $types) {
            if (Test-Path -LiteralPath "$($s.FullName)\$t") {
                foreach ($f in [IO.Directory]::GetFiles("$($s.FullName)\$t")) { [IO.File]::Copy($f, "$Data\$t\$([IO.Path]::GetFileName($f))", $true) }
            }
        }
        foreach ($l in [IO.File]::ReadAllLines("$($s.FullName)\ajoutes.txt")) {
            if ($l -match '^(maps|vmaps|mmaps)\\[^\\/:]+$' -and [IO.File]::Exists("$Data\$l")) { [IO.File]::Delete("$Data\$l") }
        }
        Rename-Item -LiteralPath $s.FullName -NewName ($s.Name -replace '^sauvegarde', 'annulee')
        Fin 'OK : tes anciennes cartes sont revenues. / Your previous maps are back.' 0
    }

    Write-Host 'Comparaison des fichiers... / Comparing files...'
    $aFaire = New-Object Collections.ArrayList; $total = 0; $remplace = [long]0; $neuf = [long]0
    $sha = [Security.Cryptography.SHA1]::Create()
    function Empreinte($p) { $s = [IO.File]::OpenRead($p); try { [BitConverter]::ToString($sha.ComputeHash($s)) } finally { $s.Dispose() } }
    foreach ($t in $types) {
        if (-not (Test-Path -LiteralPath "$ici\$t")) { Fin "ERREUR : le dossier $t manque a cote de ce fichier. Telecharge le module en entier. / Folder $t is missing next to this script." 1 }
        foreach ($f in [IO.Directory]::GetFiles("$ici\$t")) {
            $total++; $n = [IO.Path]::GetFileName($f); $d = "$Data\$t\$n"; $li = (New-Object IO.FileInfo $f).Length
            if ([IO.File]::Exists($d)) {
                $ld = (New-Object IO.FileInfo $d).Length
                if ($ld -eq $li -and (Empreinte $f) -eq (Empreinte $d)) { continue }
                $remplace += $ld; [void]$aFaire.Add(@($t, $n, $true))
            } else { $neuf += $li; [void]$aFaire.Add(@($t, $n, $false)) }
        }
    }
    if ($aFaire.Count -eq 0) { Fin "OK : les $total fichiers sont deja installes. Rien a faire. / Everything is already installed." 0 }
    $libre = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($Data))).AvailableFreeSpace
    $besoin = $remplace + $neuf + 300MB
    if ($libre -lt $besoin) { Fin ("ERREUR : il faut {0:N1} Go libres sur ce disque, il y en a {1:N1}. Rien n'a ete modifie. / Not enough free disk space, nothing was changed." -f ($besoin / 1GB), ($libre / 1GB)) 1 }

    # 1) sauvegarde complete avant de toucher a quoi que ce soit
    $sv = "$Data\sauvegarde-turtle-$(Get-Date -Format yyyyMMdd-HHmmss)"
    [void][IO.Directory]::CreateDirectory($sv)
    Write-Host "Sauvegarde dans / Backup in : $sv"
    foreach ($t in $types) { [void][IO.Directory]::CreateDirectory("$sv\$t") }
    foreach ($x in $aFaire) { if ($x[2]) { [IO.File]::Copy("$Data\$($x[0])\$($x[1])", "$sv\$($x[0])\$($x[1])") } }
    [IO.File]::WriteAllLines("$sv\ajoutes.txt", [string[]]@($aFaire | Where-Object { -not $_[2] } | ForEach-Object { "$($_[0])\$($_[1])" }))
    # 2) copie, puis verification de la taille
    Write-Host "Copie de $($aFaire.Count) fichiers... / Copying..."
    foreach ($x in $aFaire) {
        $a = "$ici\$($x[0])\$($x[1])"; $d = "$Data\$($x[0])\$($x[1])"
        if ([IO.File]::Exists($d)) { [IO.File]::Delete($d) }
        [IO.File]::Copy($a, $d)
        if ((New-Object IO.FileInfo $a).Length -ne (New-Object IO.FileInfo $d).Length) { throw "copie incomplete : $d" }
    }
    Fin "OK : $($aFaire.Count) fichiers installes ($total verifies). Pour revenir en arriere : ANNULER-CARTES.bat / Installed. To undo: ANNULER-CARTES.bat" 0
} catch {
    Fin "ERREUR : $($_.Exception.Message)`r`nSi la copie avait commence, lance ANNULER-CARTES.bat pour revenir en arriere. / If copying had started, run ANNULER-CARTES.bat to go back." 1
}
