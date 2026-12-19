<#
.SYNOPSIS
Script de Reparo e Manutenção para Windows.

.DESCRIPTION
Este script executa uma série de comandos para realizar manutenção e reparo
no sistema Windows, incluindo limpeza de cache DNS, atualização de apps
via Winget, verificação e reparo da imagem do sistema (DISM) e dos
arquivos do sistema (SFC).

.NOTES
- Requer permissões de Administrador para execução.
- A execução pode levar um tempo considerável.
- Certifique-se de entender os termos de origem do Winget ao usar
  --accept-source-agreements.

.LINK
Baseado na discussão sobre manutenção do Windows.
#>

# Configurações iniciais
$ErrorActionPreference = "Continue" # Continua mesmo se um comando falhar

# SFC e DISM só funcionam como Administrador: avisa e sai antes de começar
$identidade = [Security.Principal.WindowsIdentity]::GetCurrent()
$ehAdmin = ([Security.Principal.WindowsPrincipal]$identidade).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $ehAdmin) {
    Write-Warning "Este script precisa ser executado como Administrador."
    Write-Host "Abra o PowerShell com 'Executar como administrador' e rode o script de novo."
    exit 1
}

Write-Host "=============================================="
Write-Host "  Iniciando Script de Reparo e Manutenção"
Write-Host "=============================================="
Write-Host "Data e Hora: $(Get-Date)"
Write-Host ""

# 1. Limpar Cache DNS
Write-Host "== Etapa 1: Limpando Cache DNS =="
try {
    ipconfig /flushdns
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Status: Cache DNS limpo com sucesso."
    } else {
        Write-Warning "Status: Erro ou aviso ao limpar cache DNS ($LASTEXITCODE)."
    }
} catch {
    Write-Error "Ocorreu um erro durante a limpeza do cache DNS: $($_.Exception.Message)"
}
Write-Host "" # Linha em branco para separação

# 2. Atualizar aplicativos via Winget
Write-Host "== Etapa 2: Verificando e Atualizando Aplicativos (Winget) =="
Write-Host "Verificando por atualizações via Winget..."
# O comando 'winget update' apenas lista atualizações, geralmente não pede termos.
winget update
Write-Host "Iniciando atualização de todos os aplicativos Winget (aceitando termos de origem)..."
# Adicionado --accept-source-agreements para aceitar automaticamente os termos
try {
    # Tenta atualizar todos os pacotes, incluindo aqueles com versões desconhecidas.
    & winget upgrade --ALL --include-unknown --accept-source-agreements --source winget
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Status: Comando de atualização Winget concluído."
    } else {
        Write-Warning "Status: Comando de atualização Winget retornou código de saída $LASTEXITCODE. Verifique a saída acima para detalhes/erros."
    }
} catch {
     Write-Error "Ocorreu um erro ao executar o comando winget: $($_.Exception.Message)"
}
Write-Host "" # Linha em branco para separação

# 3. Iniciar Verificação de Atualizações do Windows Update (Método Moderno)
Write-Host "== Etapa 3: Iniciando Verificação de Atualizações do Windows Update =="
Write-Host "Enviando comando para iniciar a verificação de atualizações (UsoClient.exe)..."
try {
    # StartInteractiveScan inicia o processo que apareceria na interface do Windows Update
    # -Wait faz o script esperar (opcional, pode fazer o script parecer travado)
    # -NoNewWindow evita abrir uma nova janela de console
    Start-Process UsoClient.exe -ArgumentList "StartInteractiveScan" -Wait -NoNewWindow -ErrorAction SilentlyContinue
    Write-Host "Status: Comando para iniciar a verificação do Windows Update enviado."
    Write-Host "Verifique as configurações de atualização do Windows para o status."
} catch {
     Write-Error "Ocorreu um erro ao tentar iniciar o Windows Update: $($_.Exception.Message)"
}
Write-Host "" # Linha em branco para separação


# O DISM vem antes do SFC: ele repara a imagem que o SFC usa como fonte.
# 4. Executar Ferramenta de Gerenciamento e Manutenção de Imagens de Implantação (DISM)
Write-Host "== Etapa 4: Executando DISM para verificar e reparar a imagem do sistema =="
Write-Host "Verificando e reparando a imagem do componente do Windows. Isso pode levar um tempo..."

# CheckHealth apenas verifica se há corrupção e registra em logs (rápido)
Write-Host "Executando DISM /CheckHealth..."
try {
    & dism /online /cleanup-image /CheckHealth
    if ($LASTEXITCODE -ne 0) { Write-Warning "Aviso: DISM CheckHealth retornou um código de erro ($LASTEXITCODE)." }
} catch { Write-Error "Erro ao executar DISM CheckHealth: $($_.Exception.Message)" }

# Scanhealth verifica a imagem do sistema em busca de corrupção (leva mais tempo)
Write-Host "Executando DISM /Scanhealth..."
try {
    & dism /online /cleanup-image /Scanhealth
     if ($LASTEXITCODE -ne 0) { Write-Warning "Aviso: DISM Scanhealth retornou um código de erro ($LASTEXITCODE)." }
} catch { Write-Error "Erro ao executar DISM Scanhealth: $($_.Exception.Message)" }


# Restorehealth repara a imagem do sistema usando o Windows Update (leva mais tempo e requer internet)
Write-Host "Executando DISM /Restorehealth..."
try {
    # Nota: DISM Restorehealth geralmente requer conexão com a internet para baixar arquivos de reparo.
    & dism /online /cleanup-image /restorehealth
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Status: DISM Restorehealth concluído com sucesso. Nenhuma corrupção encontrada ou foi reparada."
    } else {
        Write-Warning "Status: DISM Restorehealth retornou código de saída $LASTEXITCODE. Pode ter ocorrido um erro ou não foi possível reparar. Verifique os logs do DISM."
    }
} catch {
     Write-Error "Ocorreu um erro ao executar DISM Restorehealth: $($_.Exception.Message)"
}

Write-Host "" # Linha em branco para separação
# 5. Executar Verificador de Arquivos do Sistema (SFC)
Write-Host "== Etapa 5: Executando SFC /scannow =="
Write-Host "Verificando e reparando arquivos do sistema. Isso pode levar um tempo..."
try {
    # -Wait faz o script esperar o SFC terminar
    # -NoNewWindow evita abrir uma nova janela de console para o SFC
    # -PassThru captura a saída para que possamos ver o progresso se necessário, mas -Wait já lida com isso visualmente.
    $sfcProcess = Start-Process sfc -ArgumentList "/scannow" -Wait -NoNewWindow -PassThru
    if ($sfcProcess.ExitCode -eq 0) {
        Write-Host "Status: SFC /scannow concluído com sucesso. Nenhum problema de integridade encontrado ou reparado."
    } elseif ($sfcProcess.ExitCode -eq 1) {
        Write-Warning "Status: SFC /scannow encontrou problemas e NÃO conseguiu reparar todos. Verifique o log CBS.log em C:\Windows\Logs\CBS."
    } else {
        Write-Warning "Status: SFC /scannow retornou código de saída $($sfcProcess.ExitCode). Verifique o log CBS.log para detalhes."
    }
} catch {
     Write-Error "Ocorreu um erro ao executar o SFC: $($_.Exception.Message)"
}
Write-Host "" # Linha em branco para separação

Write-Host "=============================================="
Write-Host "  Script de Reparo e Manutenção Concluído"
Write-Host "=============================================="
Write-Host "Data e Hora: $(Get-Date)"

# Manter a janela aberta se executado diretamente, útil para revisar a saída
# Read-Host "Pressione Enter para sair"