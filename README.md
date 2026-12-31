<h1 align="center"><img src="imagens/cartao-en.png" width="860" alt="Darzek: PC and BIOS diagnostics for Windows"></h1>
<p align="center">English · <a href="README.pt-BR.md">Português</a></p>

Shows, in plain words, the state of your PC's BIOS, memory and security, without entering the BIOS setup. Free and open source.

<p align="center"><img src="imagens/tela-en.png" width="860" alt="Darzek main screen"></p>

| What Darzek does | What Darzek does not do |
|---|---|
| Reads the BIOS, parts, memory and security | Does not change any BIOS option and does not flash the BIOS |
| Explains what it found and what to do next | Does not "optimize", clean the registry or promise more FPS |
| Shows the whole report before you send it | No telemetry, ads or sign-up. The report only leaves if you click *Send* |
| Installs Microsoft packages or updates programs, **if you ask and confirm** | Does not install anything on its own and ships no driver |

> **Beta.** There is a test mode, off by default, with changes that are **mostly unproven on real boards**: so far, one change on one board. It is for development only and can leave a PC unable to boot.

Up to version 0.66 it was called BIOS 1-Click Tuner. If you have an older version, install the new one over it: your preferences are kept.

## What it shows

- **Board and BIOS:** model, version, date, chip size and how certain the board revision is.
- **Security:** Secure Boot, TPM 2.0 and whether the 2011 and 2023 Microsoft keys are complete.
- **Memory:** warns when it runs below its rated speed, even with XMP on, and when the sticks are in the wrong slots.
- **Solve a problem:** uses what it read on your PC to explain why Secure Boot has no keys, why a game asks for Secure Boot or TPM, or why memory is slow. It gives the steps and what not to do.
- **Windows records:** sudden shutdowns, blue screens and disk, memory or video errors, in plain words. A clue, not proof.
- **Upgrade and Build a PC:** what limits the PC today, which processors fit your board and whether the power supply can handle it, with data from official pages.
- **Business area:** checks each Secure Boot key on the board and saves a report per board.
- **Guides:** more than 30 topics, such as Secure Boot, XMP and IOMMU, with the state of your own PC.
- **Live monitor:** processor, graphics card, memory, disks and network, in real time.

In a separate menu group, **Windows programs**, and only if you ask: it installs the Microsoft packages that games use and updates the programs on the PC.

Available in 12 languages. Detail levels, from Beginner to Nerd, change how much the screen shows.

## How to use it

1. On the releases page, choose one. All three do the same thing:
   - **Portable:** `Darzek_portatil.exe`. A single file, no installation.
   - **Installer:** `Darzek_v…_instalador.exe`. Creates the shortcut and the uninstaller.
   - **Folder:** the `.zip`, with the code in plain text files. **Extract everything** before opening it.
2. Open it and accept the administrator request. Windows only lets a program read the BIOS that way.
3. Windows may show a blue SmartScreen warning, because the files are not digitally signed yet. Before you continue, check the file in PowerShell and compare it with `SHA256SUMS.txt` on the same page:

   ```
   Get-FileHash .\Darzek_portatil.exe
   ```

   If it matches, click *More info* and *Run anyway*. If it does not, do not use it. Do not turn off your antivirus.

**Made for** Windows 11 with UEFI BIOS, on Intel or AMD PCs. Not yet tested on Windows 10 or on laptops.

## Privacy and security

What it reads, what it keeps and when it uses the internet: [PRIVACY.md](PRIVACY.md). Security limits and how to report a flaw: [SECURITY.md](SECURITY.md). Terms: [TERMOS.md](TERMOS.md). These documents are in Portuguese for now.

## Contributing

The code is in `programa/`. The file table, the build steps and how to add a language or a board are in the [Portuguese README](README.pt-BR.md). To see the screen with a simulated BIOS, download this repository and run `programa\EXECUTAR_BIOS_TUNER.bat -Demo`.

Brand and product names belong to their owners and are used only to describe what the program reads. This project is not affiliated with them.

## License

[GPL-3.0](LICENSE). Copyright (C) 2026 Brendon ([Noturno30](https://github.com/Noturno30)). No warranty. Third-party items: [TERCEIROS.md](TERCEIROS.md).

## AI assistance

AI tools helped write the code and the texts, with review and testing by the author.
