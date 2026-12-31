# Termos de uso em RTF, um por idioma, para o instalador. As frases sao as mesmas da tela do programa.
param([Parameter(Mandatory)][string]$Saida)
$ErrorActionPreference = 'Stop'; . "$PSScriptRoot\programa\idiomas.ps1"; $null = New-Item -ItemType Directory -Force $Saida
foreach ($id in 'pt', 'es', 'en') {
    Set-Idioma $id; $rtf = New-Object Text.StringBuilder '{\rtf1\ansi\deff0{\fonttbl{\f0 Segoe UI;}}{\colortbl;\red127\green184\blue230;}\f0\fs20 '
    $esc = { param($t) -join ((T $t).ToCharArray() | ForEach-Object { if ($_ -in '\', '{', '}') { "\$_" } elseif ([int]$_ -gt 127) { "\u$([int][int16]([int]$_))?" } else { $_ } }) }
    foreach ($l in [IO.File]::ReadAllText("$PSScriptRoot\TERMOS.md") -split '\r?\n') {
        $l = $l -replace '\[([^\]]+)\]\([^)]+\)', '$1'; if (-not $l.Trim()) { continue }
        $null = $rtf.Append($(if ($l.StartsWith('# ')) { "{\b\fs32 $(& $esc $l.Substring(2))\par}" } elseif ($l.StartsWith('## ')) { "{\sb200\b\cf1\fs22 $(& $esc $l.Substring(3))\par}" } elseif ($l.StartsWith('- ')) { "{\li300\sb60 \u8226?  $(& $esc $l.Substring(2))\par}" } else { "{\sb80 $(& $esc $l)\par}" }))
    }
    [IO.File]::WriteAllText("$Saida\$id.rtf", $rtf.Append('}').ToString(), [Text.Encoding]::ASCII)
}
