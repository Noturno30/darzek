# Manutencao: baixa de novo as chaves oficiais da Microsoft (versao fixa, conferida por SHA256).
# Quem usa o programa nao precisa rodar: as pastas chaves e certificados ja vem prontas.
# Para atualizar a DBX: troque a versao e os hashes abaixo pelos da release nova.
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
$tmp = Join-Path $env:TEMP "tuner_$([Guid]::NewGuid().ToString('N'))"
$null = New-Item -ItemType Directory $tmp
foreach ($d in 'chaves', 'certificados\1_DB', 'certificados\2_DBX', 'certificados\3_KEK', 'certificados\4_PK') {
    $null = New-Item -ItemType Directory -Force "$PSScriptRoot\$d"
}
function Get-Arquivo($url, $destino, $sha) {
    Write-Host "Baixando $(Split-Path $destino -Leaf)"
    $parcial = Join-Path $tmp ([Guid]::NewGuid().ToString('N'))
    Invoke-WebRequest $url -OutFile $parcial -UseBasicParsing
    if ((Get-FileHash $parcial -Algorithm SHA256).Hash -ne $sha) { throw "SHA256 nao confere: $url" }
    Move-Item $parcial $destino -Force
}
try {
    $ms = 'https://raw.githubusercontent.com/microsoft/secureboot_objects/v1.7.2'
    $c = "$PSScriptRoot\certificados"
    Get-Arquivo "$ms/PreSignedObjects/DB/Certificates/MicWinProPCA2011_2011-10-19.der" "$c\1_DB\Windows_Production_PCA_2011.der" E8E95F0733A55E8BAD7BE0A1413EE23C51FCEA64B3C8FA6A786935FDDCC71961
    Get-Arquivo "$ms/PreSignedObjects/DB/Certificates/MicCorUEFCA2011_2011-06-27.der" "$c\1_DB\Microsoft_UEFI_CA_2011.der" 48E99B991F57FC52F76149599BFF0A58C47154229B9F8D603AC40D3500248507
    Get-Arquivo "$ms/PreSignedObjects/DB/Certificates/windows%20uefi%20ca%202023.der" "$c\1_DB\Windows_UEFI_CA_2023.der" 076F1FEA90AC29155EBF77C17682F75F1FDD1BE196DA302DC8461E350A9AE330
    Get-Arquivo "$ms/PreSignedObjects/DB/Certificates/microsoft%20uefi%20ca%202023.der" "$c\1_DB\Microsoft_UEFI_CA_2023.der" F6124E34125BEE3FE6D79A574EAA7B91C0E7BD9D929C1A321178EFD611DAD901
    Get-Arquivo "$ms/PreSignedObjects/DB/Certificates/microsoft%20option%20rom%20uefi%20ca%202023.der" "$c\1_DB\Microsoft_Option_ROM_CA_2023.der" E5BE3E64C6E66A281457ECDECE0D6D0787577AAD2A3A0144262C10C14BA8D8F1
    Get-Arquivo "$ms/PostSignedObjects/DBX/amd64/DBXUpdate.bin" "$c\2_DBX\dbxupdate_x64.bin" 2089E3125E611376CB44326B5765674255443B2484F88DE97251939D18055F68
    Get-Arquivo "$ms/PreSignedObjects/KEK/Certificates/MicCorKEKCA2011_2011-06-24.der" "$c\3_KEK\Microsoft_KEK_CA_2011.der" A1117F516A32CEFCBA3F2D1ACE10A87972FD6BBE8FE0D0B996E09E65D802A503
    Get-Arquivo "$ms/PreSignedObjects/KEK/Certificates/microsoft%20corporation%20kek%202k%20ca%202023.der" "$c\3_KEK\Microsoft_KEK_2K_CA_2023.der" 3CD3F0309EDAE228767A976DD40D9F4AFFC4FBD5218F2E8CC3C9DD97E8AC6F9D
    Get-Arquivo "$ms/PreSignedObjects/PK/Certificate/WindowsOEMDevicesPK.der" "$c\4_PK\Windows_OEM_Devices_PK.der" 2F569E8EDAF9657DC4951C29598725255C7F821472DB71374211FE44D082546F

    # Bancos prontos da Microsoft (2011 + 2023), usados pelo painel
    Get-Arquivo 'https://github.com/microsoft/secureboot_objects/releases/download/v1.7.2/edk2-x64-secureboot-binaries.zip' "$tmp\ms.zip" 7BD2CC500ABBCCC2FC41E746C454AD5946B70D22799C0639EEDD4F36001C5FEF
    Expand-Archive "$tmp\ms.zip" "$tmp\ms"
    $fw = "$tmp\ms\LegacyFirmwareDefaults\Firmware"
    Copy-Item "$fw\Default3PDb.bin" "$PSScriptRoot\chaves\db.bin" -Force
    Copy-Item "$fw\DefaultKek.bin" "$PSScriptRoot\chaves\KEK.bin" -Force
    Copy-Item "$fw\DefaultDbx.bin" "$PSScriptRoot\chaves\dbx.bin" -Force
    Copy-Item "$fw\DefaultPk.bin" "$PSScriptRoot\chaves\PK.bin" -Force

} finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }

Write-Host "`n[OK] Chaves e certificados atualizados." -ForegroundColor Green
