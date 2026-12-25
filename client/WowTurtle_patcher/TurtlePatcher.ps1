# TurtlePatcher.ps1 - creates WowTurtle.exe from Wow.exe (WoW 3.3.5a build 12340).
# Wow.exe is NEVER modified. The player chooses which exe to start.
# Fix: the character-create screen of 12340 has a fixed table for races 0..21;
# the High Elf (race 22) crashed the client. The table is moved into a new
# section (.ghrace) and enlarged to races 0..63.

$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$src  = Join-Path $here 'Wow.exe'
$dst  = Join-Path $here 'WowTurtle.exe'

function Fail($msg) {
    Write-Host ''
    Write-Host "ERREUR / ERROR : $msg" -ForegroundColor Red
    Write-Host 'Rien n''a ete modifie. / Nothing was changed.'
    Read-Host 'Entree pour fermer / Enter to close' | Out-Null
    exit 1
}

Write-Host '=== Turtle content - patcher WowTurtle.exe ==='
if (-not (Test-Path $src)) { Fail "Wow.exe introuvable dans $here (mettez ce patcher dans le dossier du jeu / put this patcher in the game folder)" }

$d = [System.IO.File]::ReadAllBytes($src)
function U16($o) { [BitConverter]::ToUInt16($d, $o) }
function U32($o) { [BitConverter]::ToUInt32($d, $o) }
function W32($o, [uint32]$v) { [BitConverter]::GetBytes($v).CopyTo($d, $o) }

if ($d.Length -lt 0x400 -or $d[0] -ne 0x4D -or $d[1] -ne 0x5A) { Fail 'Wow.exe n''est pas un executable valide' }
$pe    = U32 0x3C
if ((U32 $pe) -ne 0x00004550) { Fail 'en-tete PE invalide' }
$nsec  = U16 ($pe + 6)
$optsz = U16 ($pe + 20)
$opt   = $pe + 24
$sh    = $opt + $optsz
$base  = U32 ($opt + 28)
if ($base -ne 0x400000) { Fail 'ImageBase inattendue (pas un Wow.exe 3.3.5a 12340 32 bits)' }

# already patched?
for ($i = 0; $i -lt $nsec; $i++) {
    $name = [System.Text.Encoding]::ASCII.GetString($d, $sh + 40 * $i, 8).TrimEnd([char]0)
    if ($name -eq '.ghrace') { Fail 'ce Wow.exe est deja patche (section .ghrace presente)' }
}

function Off([uint32]$va) {
    $rva = $va - $base
    for ($i = 0; $i -lt $nsec; $i++) {
        $s  = $sh + 40 * $i
        $vs = U32 ($s + 8); $vaS = U32 ($s + 12); $rs = U32 ($s + 16); $rp = U32 ($s + 20)
        $sz = [Math]::Max($vs, $rs)
        if ($rva -ge $vaS -and $rva -lt ($vaS + $sz)) { return [int]($rva - $vaS + $rp) }
    }
    Fail ('adresse hors sections: 0x{0:X}' -f $va)
}

$OLD = [uint32]0x00B6B0D0
$NEW = [uint32]0x00DFD000
$refs = @(0x4E157D, 0x4E15B5, 0x4E16A3, 0x4E1C3A, 0x4E1E94, 0x4E20EE, 0x4E2127, 0x4E222A)

# 1) verify every byte we will touch BEFORE changing anything
foreach ($a in $refs) {
    if ((U32 (Off $a)) -ne $OLD) { Fail ('octets inattendus a 0x{0:X} : ce n''est pas un Wow.exe 12340 compatible' -f $a) }
}
$oMem  = Off 0x4E1C33
$oLoop = Off 0x4E1E98
$expMem  = [byte[]](0x68,0xB0,0x00,0x00,0x00)
$expLoop = [byte[]](0xC7,0x45,0xFC,0x16,0x00,0x00,0x00)
for ($k = 0; $k -lt 5; $k++) { if ($d[$oMem + $k]  -ne $expMem[$k])  { Fail 'octets inattendus (memset)' } }
for ($k = 0; $k -lt 7; $k++) { if ($d[$oLoop + $k] -ne $expLoop[$k]) { Fail 'octets inattendus (boucle)' } }
$s = $sh + 40 * $nsec
for ($k = 0; $k -lt 40; $k++) { if ($d[$s + $k] -ne 0) { Fail 'pas de place pour une nouvelle section' } }
$sizeOfImage = U32 ($opt + 56)
# new section goes right after the last one
$last = $sh + 40 * ($nsec - 1)
$lastEnd = (U32 ($last + 12)) + [Math]::Max((U32 ($last + 8)), (U32 ($last + 16)))
$lastEnd = [uint32]([Math]::Ceiling($lastEnd / 0x1000) * 0x1000)
if ($lastEnd -ne 0x9FD000 -or $sizeOfImage -ne 0x9FD000) { Fail 'disposition des sections inattendue' }

# 2) patch (in memory)
foreach ($a in $refs) { W32 (Off $a) $NEW }
W32 ($oMem + 1) 0x200      # memset: 128 entries * 4 bytes
W32 ($oLoop + 3) 64        # clean-up loop: 64 races
$hdr = New-Object byte[] 40
[System.Text.Encoding]::ASCII.GetBytes('.ghrace').CopyTo($hdr, 0)
[BitConverter]::GetBytes([uint32]0x1000).CopyTo($hdr, 8)       # VirtualSize
[BitConverter]::GetBytes([uint32]0x9FD000).CopyTo($hdr, 12)    # VirtualAddress
[BitConverter]::GetBytes([uint32]3221225600).CopyTo($hdr, 36)  # uninitialised, read/write
$hdr.CopyTo($d, $s)
[BitConverter]::GetBytes([uint16]($nsec + 1)).CopyTo($d, $pe + 6)
W32 ($opt + 56) 0x9FE000   # SizeOfImage

# 3) write the NEW file only
if (Test-Path $dst) {
    $bak = Join-Path $here ('WowTurtle.exe.old_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
    Move-Item $dst $bak
    Write-Host "Ancien WowTurtle.exe renomme en $bak"
}
[System.IO.File]::WriteAllBytes($dst, $d)
$h = (Get-FileHash $dst -Algorithm SHA256).Hash
Write-Host ''
Write-Host 'OK : WowTurtle.exe cree. Wow.exe n''a pas ete touche.' -ForegroundColor Green
Write-Host "SHA256 WowTurtle.exe : $h"
Write-Host 'Lancez WowTurtle.exe pour jouer avec les Haut-elfes / Start WowTurtle.exe to play High Elves.'
Read-Host 'Entree pour fermer / Enter to close' | Out-Null
