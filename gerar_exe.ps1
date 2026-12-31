# Gera o .exe unico a partir do codigo desta pasta: junta os .ps1 em um so e poe tudo dentro.
# Uso: .\gerar_exe.ps1 -Saida arquivo.exe   (-SemAdmin: so para os testes, nao pede administrador)
param([Parameter(Mandatory)][string]$Saida, [string]$Origem, [switch]$SemAdmin)
$ErrorActionPreference = 'Stop'; if (-not $Origem) { $Origem = $PSScriptRoot }   # como padrao do parametro viria vazio no PowerShell 5.1
$prog = "$Origem\programa"; $tmp = Join-Path $env:TEMP "tuner_exe_$([Guid]::NewGuid().ToString('N'))"; $null = New-Item -ItemType Directory $tmp
try {
    # cada ". $PSScriptRoot\x.ps1" vira o conteudo do arquivo
    function Join-Codigo([string]$arq) {
        [regex]::Replace([IO.File]::ReadAllText($arq), '(?m)^\. "\$PSScriptRoot\\(\w+)\.ps1"[ \t]*\r?$', { param($m) (Join-Codigo "$prog\$($m.Groups[1].Value).ps1").TrimStart([char]0xFEFF) })
    }
    $codigo = (Join-Codigo "$prog\painel.ps1").TrimStart([char]0xFEFF); [IO.File]::WriteAllText("$tmp\programa.ps1", $codigo, [Text.UTF8Encoding]::new($true))
    $e = $null; $null = [Management.Automation.Language.Parser]::ParseInput($codigo, [ref]$null, [ref]$e); if ($e) { throw "O codigo junto nao fecha: $($e[0].Message)" }
    if ($codigo -match '(?m)^\. "\$PSScriptRoot') { throw 'Sobrou um arquivo .ps1 por juntar.' }
    $rec = [ordered]@{ 'programa.ps1' = "$tmp\programa.ps1" }
    foreach ($f in 'darzek.ico', 'darzek_teste.ico', 'novidades.json', 'banco.json') { $rec[$f] = "$prog\$f" }
    foreach ($d in @('telas', '*.xaml'), @('lang', '*.json'), @('mapas', '*.json'), @('chaves', '*.bin'), @('sons', '*.wav'), @('fundos', '*.mp4')) { foreach ($f in Get-ChildItem -LiteralPath "$prog\$($d[0])" -Filter $d[1] -File -Recurse) { $rec[$f.FullName.Substring((Resolve-Path -LiteralPath $prog).Path.Length + 1).Replace('\', '/')] = $f.FullName } }
    foreach ($f in 'README.md', 'README.pt-BR.md', 'LICENSE', 'PRIVACY.md', 'SECURITY.md', 'TERMOS.md', 'TERCEIROS.md') { $rec["documentos/$f"] = "$Origem\$f" }
    # a letra entra no formato que o WPF procura: um pacote com o nome do .exe
    $pf = "$tmp\letra.resources"; $rw = New-Object Resources.ResourceWriter $pf
    foreach ($f in Get-ChildItem -LiteralPath "$prog\fontes" -Filter *.ttf) { $rw.AddResource("fontes/$($f.Name.ToLower())", (New-Object IO.MemoryStream (, [IO.File]::ReadAllBytes($f.FullName)))) }; $rw.Close()
    $rec["$([IO.Path]::GetFileNameWithoutExtension($Saida)).g.resources"] = $pf; $rec['documentos/OFL.txt'] = "$prog\fontes\OFL.txt"
    $vs = [regex]::Match([IO.File]::ReadAllText("$prog\tuner_core.ps1"), "\`$Versao = '([\d.]+)").Groups[1].Value
    [IO.File]::WriteAllText("$tmp\versao.cs", "using System.Reflection; [assembly: AssemblyTitle(`"Darzek`")] [assembly: AssemblyProduct(`"Darzek`")] [assembly: AssemblyDescription(`"Diagnostico de PC e BIOS`")] [assembly: AssemblyVersion(`"$vs`")] [assembly: System.Runtime.Versioning.TargetFramework(`".NETFramework,Version=v4.8`")]")
    $man = [IO.File]::ReadAllText("$prog\iniciar.manifest"); if ($SemAdmin) { $man = $man.Replace('requireAdministrator', 'asInvoker') }; [IO.File]::WriteAllText("$tmp\app.manifest", $man)
    $sma = (Get-ChildItem "$env:WINDIR\Microsoft.NET\assembly\GAC_MSIL\System.Management.Automation\*\System.Management.Automation.dll")[0].FullName
    # os argumentos vao em arquivo: a lista de partes passa do limite da linha de comando
    $a = @('/nologo', '/codepage:65001', '/optimize+', '/target:winexe', "/out:`"$Saida`"", "/win32icon:`"$prog\darzek.ico`"", "/win32manifest:`"$tmp\app.manifest`"", "/r:`"$sma`"") + @($rec.Keys | ForEach-Object { "/resource:`"$($rec[$_])`",$_" }) + @("`"$prog\exe.cs`"", "`"$prog\nativo.cs`"", "`"$prog\abertura.cs`"", "`"$prog\monitor.cs`"", "`"$prog\visor.cs`"", "`"$prog\telinha.cs`"", "`"$tmp\versao.cs`"")
    [IO.File]::WriteAllLines("$tmp\args.rsp", [string[]]$a, [Text.UTF8Encoding]::new($true))
    & "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /noconfig "@$tmp\args.rsp" /r:System.dll /r:System.Core.dll /r:System.Windows.Forms.dll /r:System.Drawing.dll /r:System.Management.dll /r:System.Xaml.dll "/lib:$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\WPF" /r:PresentationFramework.dll /r:PresentationCore.dll /r:WindowsBase.dll | Where-Object { $_ }
    if ($LASTEXITCODE) { throw 'O .exe nao compilou.' }
    "$Saida ($([math]::Round((Get-Item -LiteralPath $Saida).Length / 1KB)) KB, $($rec.Count) partes)"
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
