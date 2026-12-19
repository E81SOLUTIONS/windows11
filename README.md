# Windows 11 maintenance script

PowerShell script that runs the usual Windows repair and update steps in one go.

| Step | What it does | Command |
|---|---|---|
| 1 | Clears the DNS cache | `ipconfig /flushdns` |
| 2 | Updates installed apps | `winget upgrade --all` |
| 3 | Starts a Windows Update scan | `UsoClient StartInteractiveScan` |
| 4 | Checks and repairs the system image | `DISM /CheckHealth`, `/ScanHealth`, `/RestoreHealth` |
| 5 | Checks and repairs system files | `sfc /scannow` |

## Before you run it

- Step 2 updates **every** app that winget can update. Save your work first.
- You need an administrator PowerShell and an internet connection.
- Steps 4 and 5 can take a long time.

## How to run

Open PowerShell with **Run as administrator**, go to the folder with the script and run:

```powershell
powershell -ExecutionPolicy Bypass -File .\Windows.ps1
```

The messages on screen are in Brazilian Portuguese.

## Português

Script em PowerShell que limpa o cache DNS, atualiza os aplicativos pelo winget, procura atualizações do Windows e repara a
imagem (DISM) e os arquivos do sistema (SFC). Abra o PowerShell como administrador e rode o comando acima. A etapa 2 atualiza
todos os aplicativos que o winget conseguir, então salve seu trabalho antes.

## Contact

[E81 Solutions](https://e81.uk)
