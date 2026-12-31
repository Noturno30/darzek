# Area da empresa: as chaves do Secure Boot de cada placa. Ver, qualquer versao ve. Instalar e pedir atualizacao, so com $PermiteGravar (modo de teste).
$PapelChave = [ordered]@{ PK = 'Chave principal'; KEK = 'Chave que autoriza trocas'; db = 'Quem pode iniciar'; dbx = 'Quem foi bloqueado' }
$ExplicaChave = @{
    PK  = 'É a dona das chaves da placa: só ela autoriza trocar a KEK. Cada fabricante coloca a sua.'
    KEK = 'Autoriza a Microsoft a atualizar as listas db e dbx pelo Windows. O certificado de 2023 substitui o de 2011, que venceu em 2026.'
    db  = 'É a lista do que pode iniciar o PC, como o Windows. Os certificados de 2023 substituem os de 2011, que venceram em 2026.'
    dbx = 'É a lista do que foi bloqueado por falha de segurança. As atualizações do Windows aumentam essa lista.'
}
$GuidSha256 = [Guid]'c1c41626-504c-4092-aca9-41f936934328'
# Quantos bloqueios a dbx tem. Lista cortada da erro: leitura pela metade nao vale como leitura.
function Get-TotalBloqueios([byte[]]$b) {
    $o = 0; $n = 0
    while ($b -and $o -lt $b.Length) {
        if ($b.Length - $o -lt 28) { throw 'Lista de assinaturas truncada.' }; $tam = [BitConverter]::ToUInt32($b, $o + 16); $cab = [BitConverter]::ToUInt32($b, $o + 20); $item = [BitConverter]::ToUInt32($b, $o + 24)
        if ($tam -lt 28 -or $o + $tam -gt $b.Length -or $item -le 16) { throw 'Lista de assinaturas inválida.' }; $n += [math]::Floor(($tam - 28 - $cab) / $item); $o += $tam
    }
    $n
}
# O que o Windows ja fez com os certificados de 2023, segundo ele mesmo.
function Get-ServicoChaves {
    $r = 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot'; $s = Get-ItemProperty "$r\Servicing" -ErrorAction SilentlyContinue
    [pscustomobject]@{ Estado = "$($s.UEFICA2023Status)"; Erro = [int64]$s.UEFICA2023Error; Pendente = [int64](Get-ItemProperty $r -ErrorAction SilentlyContinue).AvailableUpdates }
}
# Uma linha por chave: se existe, de quem e, ate quando vale e o que falta. Certa = as quatro foram lidas sem erro.
function Get-AuditoriaChaves($d) {
    $certa = [bool]($d.Uefi -and $d.ChavesLidas)
    $itens = foreach ($n in $PapelChave.Keys) {
        $i = [pscustomobject]@{ Nome = $n; Papel = $PapelChave[$n]; Tem = $false; Tom = 'nao'; Diz = 'não deu para ler'; Certs = @() }
        if ($certa) {
            try {
                $b = Get-Var $n; $i.Tem = [bool]$b; $i.Certs = @(if ($b) { Get-EslCerts $b | ForEach-Object { [pscustomobject]@{ Nome = $_.GetNameInfo('SimpleName', $false); Ate = $_.NotAfter } } })
                $falta = @(if ($b -and $n -in 'KEK', 'db') { Get-CertsFaltando (Read-Bytes "chaves/$n.bin") $b })
                $i.Tom = if (-not $b -or $falta -or ($n -eq 'PK' -and $d.PkTeste)) { 'muda' } else { 'ok' }
                $i.Diz = if (-not $b) { 'não está na placa' } elseif ($n -eq 'PK' -and $d.PkTeste) { 'é uma chave de teste (PKfail)' } elseif ($falta) { "falta: $($falta -join ', ')" } elseif ($n -eq 'dbx') { "$(Get-TotalBloqueios $b) bloqueios" } elseif ($n -eq 'PK') { "dona: $($i.Certs[0].Nome)" } else { 'tem os certificados de 2011 e 2023' }
            } catch { $certa = $false; $i.Tom = 'nao'; $i.Diz = 'não deu para ler' }
        }
        $i
    }
    [pscustomobject]@{ Certa = $certa; Itens = @($itens); Servico = Get-ServicoChaves }
}
# Nas 47 BIOS de placas sem marca do banco da equipe, 37 trazem de fabrica a "DO NOT TRUST - AMI Test PK": restaurar as chaves de fabrica poe a chave de teste de volta.
# O proximo passo da placa, um de cada vez, na ordem em que as coisas dependem uma da outra.
function Get-VereditoChaves($d, $a) {
    $v = { param($id, $tom, $t, $x) [pscustomobject]@{ Id = $id; Tom = $tom; Titulo = $t; Texto = $x } }
    if (-not $d.Uefi) { & $v 'legado' 'muda' 'O Windows está no modo antigo' 'O Secure Boot só funciona em UEFI, com o disco em GPT. Isso vem antes das chaves.' }
    elseif (-not $a.Certa) { & $v 'naoleu' 'nao' 'Não deu para ler todas as chaves' 'Sem uma leitura completa, nada é instalado. Pode ser que esta placa não tenha suporte a Secure Boot.' }
    elseif ($d.SetupMode) { & $v 'semchaves' 'muda' 'Esta placa está sem a chave principal' 'É comum em placa sem marca. As chaves oficiais da Microsoft podem ser instaladas pelo Windows, sem gravar nem atualizar a BIOS.' }
    elseif ($d.PkTeste) { & $v 'teste' 'muda' 'A chave principal é de teste' 'A fabricante deixou uma chave de teste, falha conhecida como PKfail. É comum em placa sem marca. O Secure Boot liga, mas protege menos, e algum jogo pode recusar.' }
    elseif ($d.Faltando) { & $v 'faltam' 'muda' 'Faltam certificados novos da Microsoft' 'O Windows tem um caminho oficial para colocar os de 2023 na placa. Ele só funciona com o Secure Boot ligado.' }
    elseif (-not $d.Tpm2) { & $v 'tpm' 'muda' 'As chaves estão certas. Falta o TPM 2.0' (Get-TextoTpm $d) }
    elseif (-not $d.SbLigado) { & $v 'desligado' 'muda' 'As chaves estão certas. Falta ligar o Secure Boot' 'Entre na BIOS, desligue o CSM e ligue o Secure Boot.' }
    else { & $v 'pronta' 'ok' 'Secure Boot, chaves e TPM 2.0 estão certos' 'É o que jogos como Valorant e Call of Duty pedem da placa. Cada jogo ainda pode pedir outras coisas, e as regras mudam.' }
}
# Caminho da propria Microsoft: marca o pedido e chama a tarefa do Windows. Quem escreve na placa e o Windows, com arquivos assinados por ela.
# support.microsoft.com, "Registry key updates for Secure Boot", lido em 31/12/2026.
function Request-ChavesWindows {
    if (-not $PermiteGravar) { throw 'Esta versão só faz diagnóstico.' }
    if ((Get-SecureBootUEFI -Name SetupMode).Bytes[0] -eq 1) { throw 'A placa está sem a chave principal. O Windows não atualiza assim.' }
    if (-not (Confirm-SecureBootUEFI)) { throw 'O Windows só atualiza as chaves com o Secure Boot ligado.' }
    $t = Get-ScheduledTask -TaskPath '\Microsoft\Windows\PI\' -TaskName 'Secure-Boot-Update' -ErrorAction SilentlyContinue
    if (-not $t -or "$($t.State)" -eq 'Disabled') { throw 'A tarefa do Windows que atualiza as chaves não existe ou está desligada. Instale as atualizações do Windows e tente de novo.' }
    Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot' -Name AvailableUpdates -Value 0x5944 -Type DWord -ErrorAction Stop; $t | Start-ScheduledTask -ErrorAction Stop
}
# --- Backup das chaves fora do disco do Windows ---
function Get-DiscoDaLetra([string]$letra) { try { [int](Get-Partition -DriveLetter $letra -ErrorAction Stop).DiskNumber } catch { -1 } }
# Por que a pasta nao serve. Vazio = serve. Outra letra no mesmo disco nao vale: se ele nao abrir, a copia vai junto.
function Get-RecusaDisco([string]$pasta) {
    if ($pasta -like '\\*') { return }
    $l = "$pasta"[0]; $tipo = try { "$(([IO.DriveInfo]"$l").DriveType)" } catch { '' }; if ($tipo -in 'Network', 'Removable') { return }
    $a = Get-DiscoDaLetra $l; $w = Get-DiscoDaLetra $env:SystemDrive[0]
    if ($a -lt 0 -or $w -lt 0) { 'Não consegui confirmar em que disco essa pasta fica. Escolha um pendrive ou um HD externo.' } elseif ($a -eq $w) { 'Essa pasta fica no mesmo disco do Windows. Escolha um pendrive, um HD externo, um segundo disco ou uma pasta de rede.' }
}
# As chaves como estao, o relatorio e o SHA-256 de cada arquivo, relidos do destino. Devolve a pasta criada.
function Save-BackupChaves([string]$onde, $d, $a, [string]$etiqueta) {
    if (-not $a.Certa) { throw 'Sem uma leitura completa, não dá para guardar as chaves.' }
    $p = "$($onde.TrimEnd('\'))\Darzek - chaves $(Get-NomeLimpo $d.PlacaNome) $(Get-Date -Format 'yyyyMMdd_HHmmss')"; $null = [IO.Directory]::CreateDirectory($p); $l = @()
    foreach ($i in $a.Itens | Where-Object Tem) {
        $b = Get-Var $i.Nome; if (-not $b) { throw 'Sem uma leitura completa, não dá para guardar as chaves.' }; $f = "$p\$($i.Nome).bin"; [IO.File]::WriteAllBytes($f, $b); $h = Get-HashBytes $b
        if ((Get-HashBytes ([IO.File]::ReadAllBytes($f))) -ne $h) { throw 'A cópia não ficou igual às chaves da placa.' }; $l += "$h  $($i.Nome).bin"
    }
    [IO.File]::WriteAllLines("$p\SHA256SUMS.txt", [string[]]$l); [IO.File]::WriteAllText("$p\relatorio.txt", (T (New-RelatorioPlaca $d $a $etiqueta @())), [Text.UTF8Encoding]::new($true)); $p
}
function Get-LinhasChaves($a) { foreach ($i in $a.Itens) { "$($i.Nome): $($i.Diz)"; if ($i.Nome -ne 'dbx') { foreach ($c in $i.Certs) { "    $($c.Nome), até $($c.Ate.ToString('dd/MM/yyyy'))" } } } }
# Um arquivo por placa. A etiqueta e o que o tecnico digitar; o programa nao poe numero de serie.
function New-RelatorioPlaca($d, $a, [string]$etiqueta, [string[]]$antes) {
    $v = Get-VereditoChaves $d $a
    @('=== RELATÓRIO DA PLACA ===', "Etiqueta: $(if ($etiqueta) { $etiqueta } else { 'sem etiqueta' })", "Data: $(Get-Date -Format 'dd/MM/yyyy HH:mm')", "Programa: Darzek $Versao", '', "Placa-mãe: $($d.PlacaNome)", "BIOS: $($d.Bios)", "Processador: $($d.Cpu)", "Windows: $($d.Windows)", '',
        "Resultado: $($v.Titulo)", "Boot: $(if ($d.Uefi) { 'UEFI' } else { 'Legacy' })", "Disco: $($d.Particao)", "TPM 2.0: $(Get-TextoTpm $d)", "Secure Boot: $(if ($d.SbLigado) { 'ativo' } else { 'desativado' })", "Certificados de 2023, segundo o Windows: $(if ($a.Servico.Estado) { $a.Servico.Estado } else { 'sem informação' })$(if ($a.Servico.Erro) { " (erro $($a.Servico.Erro))" })", '') +
    $(if ($antes) { @('[CHAVES ANTES]') + $antes + @('', '[CHAVES DEPOIS]') } else { '[CHAVES]' }) + @(Get-LinhasChaves $a) + @('', $(if ($antes) { 'As chaves foram instaladas pelo Windows. O arquivo da BIOS não foi gravado nem atualizado.' } else { 'Só leitura: nada foi mudado nesta placa.' })) -join "`r`n"
}
