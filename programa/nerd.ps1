# Modo nerd: junta tudo o que da para ler. So leitura, e nada que identifique a pessoa ou o PC
# (numero de serie, UUID, endereco de rede, nome do computador e de usuario ficam de fora).

# O Windows leva mais de 1 segundo para montar esta lista: o painel pede logo na abertura, e a leitura completa so recolhe.
function Get-UltimaAtualizacao { $k = Get-CimInstance Win32_QuickFixEngineering -ErrorAction SilentlyContinue | Where-Object InstalledOn | Sort-Object InstalledOn | Select-Object -Last 1; if ($k) { "$($k.HotFixID), $(([datetime]$k.InstalledOn).ToString('dd/MM/yyyy'))" } }
# O que muda a cada segundo. Leve: o Modo nerd le de novo ao abrir, mesmo aproveitando o resto.
function Get-Agora {
    $o = Get-CimInstance Win32_OperatingSystem; $h = (Get-Date) - $o.LastBootUpTime
    @{
        'Memória em uso agora' = "$([math]::Round(($o.TotalVisibleMemorySize - $o.FreePhysicalMemory) / 1MB, 1)) de $([math]::Round($o.TotalVisibleMemorySize / 1MB, 1)) GB"
        'Clock agora'          = "$(@(Get-CimInstance Win32_Processor -Property CurrentClockSpeed | ForEach-Object CurrentClockSpeed) -join ' / ') MHz"
        'Ligado há'            = "$([math]::Floor($h.TotalHours)) h $($h.Minutes) min"
    }
}
# Lista de { Grupo; Item; Valor }. Se um grupo falhar, os outros continuam.
# $entre roda antes de cada grupo, com o nome dele: serve para mostrar o progresso. $tempos recebe os segundos de cada grupo.
function Get-Detalhes($d, $perguntas, [string]$motor, [scriptblock]$entre, [Collections.IDictionary]$tempos) {
    $lista = New-Object Collections.ArrayList; $agora = try { Get-Agora } catch { @{} }
    function Por([string]$item, $valor) { if ("$valor".Trim()) { $null = $lista.Add([pscustomobject]@{ Grupo = $grupo; Item = $item; Valor = "$valor".Trim() }) } }
    $sim = { param($x) if ($x) { 'sim' } else { 'não' } }
    $data = { param($x) if ($x) { ([datetime]$x).ToString('dd/MM/yyyy') } }
    $blocos = [ordered]@{
        'Placa e BIOS'   = {
            $b = Get-CimInstance Win32_BIOS
            Por 'Fabricante da placa' $d.Id[0]; Por 'Modelo da placa' $d.Id[1]; Por 'Revisão da placa' $(if ($d.Rev) { Get-TextoRevisao $d })
            Por 'Fabricante da BIOS' $b.Manufacturer; Por 'Versão da BIOS' $d.Id[2]; Por 'Data da BIOS' $d.Bios.Split('(')[-1].TrimEnd(')'); Por 'Chip da BIOS' $(if ($d.RomMb) { "$($d.RomMb) MB" })
            Por 'Versão do SMBIOS' "$($b.SMBIOSMajorVersion).$($b.SMBIOSMinorVersion)"; Por 'Leitura das opções' $motor; Por 'Variável Setup' $d.Setup
        }
        'Processador'    = {
            # so estes campos: pedir todos faz o Windows medir o uso do processador, e isso leva 1 segundo
            $cpus = @(Get-CimInstance Win32_Processor -Property Name, SocketDesignation, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed, L2CacheSize, L3CacheSize, Caption, VirtualizationFirmwareEnabled)
            foreach ($c in $cpus) {
                Por 'Modelo' $c.Name; Por 'Soquete' $c.SocketDesignation; Por 'Núcleos e threads' "$($c.NumberOfCores) / $($c.NumberOfLogicalProcessors)"; Por 'Clock base' "$($c.MaxClockSpeed) MHz"
                Por 'Cache L2' "$([math]::Round($c.L2CacheSize / 1024, 1)) MB"; Por 'Cache L3' "$([math]::Round($c.L3CacheSize / 1024, 1)) MB"; Por 'Identificação' $c.Caption
            }
            Por 'Clock agora' $agora['Clock agora']; Por 'Virtualização ligada na BIOS' $(if ((Get-CimInstance Win32_ComputerSystem).HypervisorPresent) { 'sim' } else { & $sim $cpus[0].VirtualizationFirmwareEnabled })
            $m = (Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0' -ErrorAction SilentlyContinue).'Update Revision'
            if ($m) { $v = [uint32]0; foreach ($i in 4, 0) { if (-not $v -and $m.Length -ge $i + 4) { $v = [BitConverter]::ToUInt32($m, $i) } }; if ($v) { Por 'Microcódigo' ('0x{0:X}' -f $v) } }
        }
        'Memória'        = {
            $a = @(Get-CimInstance Win32_PhysicalMemoryArray); Por 'Slots na placa' ($a | Measure-Object MemoryDevices -Sum).Sum
            Por 'Canais em uso' $(if ($d.MemCanais) { $d.MemCanais }); Por 'Memória em uso agora' $agora['Memória em uso agora']
            Por 'Máximo informado pela placa' "$([math]::Round(($a | Measure-Object MaxCapacityEx -Sum).Sum / 1MB)) GB"
            $tipos = @{ 24 = 'DDR3'; 26 = 'DDR4'; 34 = 'DDR5'; 30 = 'LPDDR4'; 35 = 'LPDDR5' }
            foreach ($m in Get-CimInstance Win32_PhysicalMemory) {
                $n = "$($m.DeviceLocator) $($m.BankLabel)".Trim()
                Por $n "$("$($m.Manufacturer)".Trim()) $("$($m.PartNumber)".Trim()), $([math]::Round($m.Capacity / 1GB)) GB $($tipos[[int]$m.SMBIOSMemoryType])"
                Por "$n, velocidade" "$($m.ConfiguredClockSpeed) MT/s"; Por "$n, voltagem" $(if ($m.ConfiguredVoltage) { "$($m.ConfiguredVoltage) mV" })
            }
            if ($d.Spd) {
                foreach ($p in $d.Spd.Pentes) {
                    Por "Pente $($p.Slot), chip" $p.Chip; Por "Pente $($p.Slot), padrão" "$($p.Jedec) MT/s"
                    foreach ($x in $p.Xmp) { Por "Pente $($p.Slot), XMP" "$($x.MTs) MT/s, $($x.Tempos), $($x.Volts) V" }
                }
                Por 'Placa de vídeo pelo CPU-Z' (($d.Spd.Gpus | ForEach-Object { "$($_.Nome)$(if ($_.Marca) { ", $($_.Marca)" })" }) -join '; ')
            } else { Por 'Dados gravados no pente' 'não lidos. Use "Peças do PC" com o CPU-Z' }
        }
        'Vídeo'          = {
            $cv = @(Get-ChavesVideo)
            foreach ($v in Get-CimInstance Win32_VideoController | Where-Object PNPDeviceID -like 'PCI*') {
                Por 'Placa de vídeo' $v.Name; $gb = Get-VramGb $v $cv
                Por 'Memória de vídeo' $(if ($gb) { "$gb GB" })
                Por 'Driver de vídeo' "$($v.DriverVersion)$(if ($v.DriverDate) { ", $(& $data $v.DriverDate)" })"
            }
            foreach ($t in $d.Telas) { Por 'Tela' (Get-TextoTela $t) }
        }
        'Monitor e som'  = {
            $txt = { param($v) (-join ($v | Where-Object { $_ } | ForEach-Object { [char]$_ })).Trim() }
            foreach ($m in Get-CimInstance -Namespace root/wmi -ClassName WmiMonitorID -ErrorAction SilentlyContinue) { Por 'Monitor' "$(& $txt $m.ManufacturerName) $(& $txt $m.UserFriendlyName)" }
            foreach ($a in Get-CimInstance Win32_SoundDevice | Where-Object PNPDeviceID -notlike 'BTH*') {   # fone Bluetooth costuma levar o nome do dono
                Por 'Som' $a.Name }
        }
        'Discos'         = {
            foreach ($p in Get-Discos) {
                Por "Disco $($p.Id)" "$($p.Nome), $($p.Gb) GB, $("$($p.Tipo) $($p.Liga)".Trim())"; Por "Disco $($p.Id), saúde" $(switch ($p.Saude) { 0 { 'boa' } 1 { 'atenção' } 2 { 'ruim' } default { 'não informada' } })
                # desgaste e temperatura: nem todo disco informa. Nome de volume fica de fora, porque costuma ser pessoal.
                $r = Get-CimAssociatedInstance -InputObject $p.Cim -ResultClassName MSFT_StorageReliabilityCounter -ErrorAction SilentlyContinue
                if (-not $r -and (Test-Admin)) { $r = $p.Cim | Get-StorageReliabilityCounter -ErrorAction SilentlyContinue }   # carrega um modulo grande: so se o jeito leve nao responder
                if ($r.Temperature) { Por "Disco $($p.Id), temperatura" "$($r.Temperature) °C" }; if ($r.PowerOnHours) { Por "Disco $($p.Id), horas ligado" $r.PowerOnHours }; if ($null -ne $r.Wear -and $p.Tipo -eq 'SSD') { Por "Disco $($p.Id), desgaste" "$($r.Wear)%" }
            }
            foreach ($v in Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3') { if ($v.Size) { Por "Unidade $("$($v.DeviceID)".TrimEnd(':'))" "$([math]::Round($v.FreeSpace / 1GB)) GB livres de $([math]::Round($v.Size / 1GB)), $($v.FileSystem)" } }
            Por 'Tabela do disco de boot' $d.Particao
        }
        'Rede'           = {
            foreach ($n in Get-Redes) { Por $n.InterfaceDescription $(if ([int](Get-Cru $n 'MediaConnectState') -eq 1) { "conectada, $(if ($n.TransmitLinkSpeed -ge 1e9) { "$([math]::Round($n.TransmitLinkSpeed / 1e9, 1)) Gbps" } else { "$([math]::Round($n.TransmitLinkSpeed / 1e6)) Mbps" })" } else { 'desconectada' }); Por "$($n.InterfaceDescription), driver" "$($n.DriverVersionString)" }
        }
        'Segurança'      = {
            Por 'Boot' $(if ($d.Uefi) { 'UEFI' } else { 'Legacy' }); Por 'Secure Boot' $(if ($d.SbLigado) { 'ativo' } else { 'desativado' }); Por 'Setup Mode' $(if ($d.ChavesLidas) { & $sim $d.SetupMode }); Por 'Chaves' (Get-TextoChaves $d)
            if ($d.ChavesLidas) {
                foreach ($n in 'PK', 'KEK', 'db') { $i = 0; foreach ($c in Get-EslCerts (Get-Var $n)) { $i++; Por "$n, certificado $i" "$($c.GetNameInfo('SimpleName', $false)), até $(& $data $c.NotAfter)$(if ($c.NotAfter -lt (Get-Date)) { if ($c.Subject -match 'Microsoft.*2011' -and -not $d.Faltando) { ' (vencido, mas o de 2023 já está na placa)' } else { ' (vencido)' } })" } }
                $x = Get-Var 'dbx'; Por 'dbx (lista de bloqueio)' $(if ($x) { "$($x.Length) bytes" } else { 'vazia' })
            }
            Por 'TPM 2.0' $(if ($d.Tpm2) { 'ativo' } else { 'inativo ou ausente' })
            if ($d.Tpm) { Por 'TPM, fabricante' $d.Tpm.Fabricante; Por 'TPM, especificação' $d.Tpm.Espec }
            Por 'Segurança por virtualização (VBS)' $d.Vbs; Por 'Integridade da memória (HVCI)' $d.Hvci
        }
        'Windows'        = {
            $o = Get-CimInstance Win32_OperatingSystem; $r = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
            Por 'Edição' $o.Caption; Por 'Versão' "$($r.DisplayVersion), $($r.CurrentBuild).$($r.UBR)"; Por 'Arquitetura' $o.OSArchitecture
            Por 'Última atualização instalada' $(if ($d.Kb) { $n = 0; while (-not $d.Kb.Pronto -and $n++ -lt 300) { Start-Sleep -Milliseconds 50 }; $d.Kb.Valor } else { Get-UltimaAtualizacao })
            Por 'PowerShell' $PSVersionTable.PSVersion; Por 'Hipervisor rodando' (& $sim (Get-CimInstance Win32_ComputerSystem).HypervisorPresent)
            Por 'Ligado há' $agora['Ligado há']
            Por 'Plano de energia' (Get-CimInstance -Namespace root/cimv2/power -ClassName Win32_PowerPlan -Filter 'IsActive=TRUE' -ErrorAction SilentlyContinue).ElementName
            $e = Get-Energia; Por 'Suspender na tomada' (Format-Espera $e.Suspender); Por 'Hibernar na tomada' (Format-Espera $e.Hibernar)
        }
        'Opções da BIOS' = {
            if (-not $perguntas) { Por 'Opções' 'Não lidas: esta placa com esta BIOS ainda não tem mapa.' }
            foreach ($q in $perguntas | Where-Object Nome -notmatch '^N/A$') { $x = $q.Opcoes | Where-Object Ativa | Select-Object -First 1; Por $q.Nome "$(if ($x) { $x.Texto } else { '?' })$(if ($q.Var) { "   [$($q.Var) 0x$('{0:X}' -f [int]$q.Offset)]" })" }
        }
    }
    foreach ($grupo in $blocos.Keys) { if ($entre) { & $entre $grupo }; $rel = [Diagnostics.Stopwatch]::StartNew(); try { & $blocos[$grupo] } catch { Por 'Leitura' 'não consegui ler esta parte' }; if ($null -ne $tempos) { $tempos[$grupo] = $rel.Elapsed.TotalSeconds } }
    $lista.ToArray()
}

# Filtra por grupo e por texto, sem ligar para acento nem maiuscula, e marca onde cada grupo comeca.
function Select-Detalhes($lista, [string]$so, [string]$busca) {
    $ci = [Globalization.CultureInfo]::InvariantCulture.CompareInfo; $modo = [Globalization.CompareOptions]'IgnoreCase, IgnoreNonSpace'; $antes = ''
    foreach ($x in $lista) {
        if ($so -and $x.Grupo -ne $so) { continue }
        if ($busca -and $ci.IndexOf("$($x.Grupo) $($x.Item) $($x.Valor)", $busca, $modo) -lt 0) { continue }
        [Tuner.Linha]@{ Titulo = $x.Grupo; VerTitulo = $(if ($x.Grupo -ne $antes) { 'Visible' } else { 'Collapsed' }); Item = $x.Item; Valor = $x.Valor }; $antes = $x.Grupo
    }
}
function Format-Detalhes($vista) { (@(foreach ($x in $vista) { if ($x.VerTitulo -eq 'Visible') { ''; "[$($x.Titulo)]" }; "$($x.Item): $($x.Valor)" }) -join "`r`n").Trim() }
