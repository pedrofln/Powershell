# ------------------------------------------------------------
# NetMessenger - Versão PowerShell (Português BR)
# Autor: Pedro Lima
# Versão: 1.0 
# Data de Lançamento: 09/01/2026
# ------------------------------------------------------------

Clear-Host
$ErrorActionPreference = "SilentlyContinue"
$ThrottleLimit = 30 # Número de mensagens simultâneas

# --- 1. Entrada de Dados ---
Write-Host "--- NetMessenger Service v2.2 (Turbo) ---" -ForegroundColor Cyan
$strMessage = Read-Host "Digite a mensagem a ser enviada para a rede"

if ([string]::IsNullOrWhiteSpace($strMessage)) {
    Write-Warning "Operação cancelada pelo usuário (mensagem vazia)."
    exit
}

Write-Host "`nDefina o escopo do envio:"
Write-Host " -> Digite * para todos os computadores do domínio"
Write-Host " -> Digite o caminho de um arquivo (ex: c:\lista.txt)"
Write-Host " -> Ou digite o nome de um único computador"
$strTarget = Read-Host "Escopo"

if ([string]::IsNullOrWhiteSpace($strTarget)) {
    Write-Warning "Operação cancelada pelo usuário."
    exit
}

# Lista que armazenará os computadores alvo
$computerList = @()

# --- 2. Lógica de Seleção de Escopo ---

# Cenário A: Domínio Inteiro (*)
if ($strTarget -eq "*") {
    try {
        Write-Host "Consultando Active Directory..." -ForegroundColor Yellow
        $searcher = [adsisearcher]"(objectClass=computer)"
        # Filtra computadores desativados
        $searcher.Filter = "(&(objectClass=computer)(!userAccountControl:1.2.840.113556.1.4.803:=2))"
        $searcher.PageSize = 1000
        $results = $searcher.FindAll()
        
        foreach ($result in $results) {
            $computerList += $result.Properties["name"][0]
        }
        
        if ($computerList.Count -eq 0) {
            Write-Warning "Nenhum computador encontrado ou erro de permissão no AD."
            exit
        }
    }
    catch {
        Write-Error "Erro ao consultar o domínio. Verifique suas permissões."
        exit
    }
}
# Cenário B: Arquivo de Texto ou Test-Path
elseif ($strTarget -match ":" -or (Test-Path $strTarget -PathType Leaf)) {
    if (Test-Path $strTarget) {
        $computerList = Get-Content $strTarget
    } else {
        Write-Error "Arquivo não encontrado: $strTarget"
        exit
    }
}
# Cenário C: Computador Único
else {
    $computerList += $strTarget
} 
# <--- O ERRO ESTAVA PROVAVELMENTE NA FALTA DESTA CHAVE ACIMA NA SUA CÓPIA

# --- 3. Configuração de Execução Paralela (Runspaces) ---

$total = $computerList.Count
Write-Host "`nPreparando envio para $total computadores com $ThrottleLimit threads..." -ForegroundColor Cyan

# Define o bloco de código que rodará em cada thread separada
$ScriptBlock = {
    param($ComputerName, $Message)
    
    # Melhoria v2.2: Passar argumentos como Array evita erros com aspas na mensagem
    $argsList = "*", "/server:$ComputerName", $Message
    
    # Executa o MSG.EXE de forma oculta
    $proc = Start-Process -FilePath "msg.exe" -ArgumentList $argsList -PassThru -Wait -WindowStyle Hidden
    
    # Retorna o resultado
    return [PSCustomObject]@{
        Computer = $ComputerName
        Success  = ($proc.ExitCode -eq 0)
    }
}

# Cria o Pool de Runspaces
$RunspacePool = [runspacefactory]::CreateRunspacePool(1, $ThrottleLimit)
$RunspacePool.Open()

$Jobs = @()

# --- 4. Disparar Tarefas (Jobs) ---
foreach ($comp in $computerList) {
    if (-not [string]::IsNullOrWhiteSpace($comp)) {
        $Job = [powershell]::Create().AddScript($ScriptBlock).AddArgument($comp).AddArgument($strMessage)
        $Job.RunspacePool = $RunspacePool
        
        $Jobs += [PSCustomObject]@{
            Computer = $comp
            Pipe     = $Job
            Result   = $Job.BeginInvoke()
        }
    }
}

# --- 5. Monitorar e Coletar Resultados ---
$sent = 0
$notSent = 0
$failedHosts = @()

# Loop enquanto houver jobs rodando
while (($Jobs | Where-Object { $_.Result.IsCompleted -eq $false }).Count -gt 0) {
    $completedCount = ($Jobs | Where-Object { $_.Result.IsCompleted -eq $true }).Count
    if ($total -gt 0) { $percent = ($completedCount / $total) * 100 } else { $percent = 0 }
    
    Write-Progress -Activity "Enviando Mensagens (Modo Paralelo)" -Status "Processando..." -PercentComplete $percent -CurrentOperation "$completedCount / $total concluídos"
    Start-Sleep -Milliseconds 200
}
Write-Progress -Activity "Enviando Mensagens (Modo Paralelo)" -Completed

# Processar resultados finais
foreach ($Job in $Jobs) {
    try {
        $Output = $Job.Pipe.EndInvoke($Job.Result)
        $Job.Pipe.Dispose()
        
        if ($Output.Success) {
            $sent++
        } else {
            $notSent++
            $failedHosts += $Output.Computer
        }
    } catch {
        $notSent++
        $failedHosts += $Job.Computer
    }
}

$RunspacePool.Close()
$RunspacePool.Dispose()

# --- 6. Relatório Final ---
Write-Host "`n--------------------------------------------------"
if ($notSent -gt 0) {
    Write-Host "Resultado: $sent mensagens enviadas com sucesso." -ForegroundColor Green
    Write-Host "Alerta: $notSent computadores falharam (Offline ou Acesso Negado)." -ForegroundColor Red
    
    if ($failedHosts.Count -lt 10) {
        Write-Host "Hosts com falha: $($failedHosts -join ', ')" -ForegroundColor DarkGray
    } else {
        Write-Host "(Consulte o log para detalhes das $notSent falhas)" -ForegroundColor DarkGray
    }
} else {
    Write-Host "Sucesso Total: $sent mensagens enviadas para todos os destinos!" -ForegroundColor Green
}
Write-Host "--------------------------------------------------"