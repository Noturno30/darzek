# Componentes de terceiros

O código do programa usa a licença GPL-3.0 (arquivo `LICENSE`). Estes itens têm termos próprios.

## Incluídos no pacote

**Chaves e certificados do Secure Boot** (`chaves\`, `certificados\`), do projeto [microsoft/secureboot_objects](https://github.com/microsoft/secureboot_objects), versão 1.7.2. Servem para comparar com as chaves da sua placa. Licença:

```
Secure Boot Objects

Copyright (C) Microsoft Corporation. All rights reserved.

SPDX-License-Identifier: BSD-2-Clause-Patent

Redistribution and use in source and binary forms, with or without modification, are permitted provided that the
following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following
   disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following
   disclaimer in the documentation and/or other materials provided with the distribution.

Subject to the terms and conditions of this license, each copyright holder and contributor hereby grants to those
receiving rights under this license a perpetual, worldwide, non-exclusive, no-charge, royalty-free, irrevocable
(except for failure to satisfy the conditions of this license) patent license to make, have made, use, offer to sell,
sell, import, and otherwise transfer this software, where such license applies only to those patent claims, already
acquired or hereafter acquired, licensable by such copyright holder or contributor that are necessarily infringed by:

(a) their Contribution(s) (the licensed copyrights of copyright holders and non-copyrightable additions of
    contributors, in source or binary form) alone; or

(b) combination of their Contribution(s) with the work of authorship to which such Contribution(s) was added by such
    copyright holder or contributor, if, at the time the Contribution is added, such addition causes such combination
    to be necessarily infringed. The patent license shall not apply to any other combinations which include the
    Contribution.

Except as expressly stated above, no rights or licenses from any copyright holder or contributor is granted under this
license, whether expressly, by implication, estoppel or otherwise.

DISCLAIMER

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES,
INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR
SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF
THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
```

**Mapas** (`mapas\`): nomes, posições e valores de opções lidos de arquivos oficiais de BIOS, para o programa entender a placa. Os arquivos de BIOS não são distribuídos. A fabricante pode pedir a retirada de um mapa em uma issue.

**Letra Figtree** (`fontes\`): Copyright 2022 The Figtree Project Authors, [github.com/erikdkennedy/figtree](https://github.com/erikdkennedy/figtree), sob a SIL Open Font License 1.1, que está em `fontes\OFL.txt`. Os arquivos são os originais. Nada é instalado no Windows.

**Conversa com o visor de 2,1 polegadas** (`visor.cs`): os comandos foram aprendidos com o projeto [turing-smart-screen-python](https://github.com/mathoudebine/turing-smart-screen-python), de Matthieu Houdebine e colaboradores (GPL-3.0-or-later), e com a documentação do [libre-panel](https://github.com/syntensa/libre-panel) (GPL-3.0). O código é outro, escrito para este programa.

**Temperatura em placas Gigabyte** (`monitor.cs`): a função de leitura foi conhecida pelo `gigabyte-wmi`, do Linux, de Thomas Weißschuh (GPL-2.0-or-later). O código é outro, escrito para este programa.

## Não incluídos

**CPU-Z**, da CPUID: usado só se já estiver instalado ou se você confirmar a instalação pelo `winget`.

**Visual C++, DirectX e .NET**, da Microsoft: não vão no pacote. São baixados dos servidores dela quando você confirma, com a licença de cada um.

Projeto independente, sem vínculo com AMI, Gigabyte, Microsoft, CPUID ou outra marca citada. Os nomes pertencem aos seus donos.
