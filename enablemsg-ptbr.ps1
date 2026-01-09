# ------------------------------------------------------------
# Enable Remote MSG - PowerShell Version
# Based on original VBScript by Pedro Lima
# Enables 'AllowRemoteRPC' for Terminal Services
# ------------------------------------------------------------

# 1. Verificação de Privilégios Administrativos
$currentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $currentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Warning "Este script precisa ser executado como Administrador para modificar o Registro."
    exit
}

# 2. Definição das Variáveis de Registro
$regPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server"
$regName = "AllowRemoteRPC"
$regValue = 1

try {
    # Verifica se o caminho existe (segurança extra)
    if (-not (Test-Path $regPath)) {
        New-Item -Path $regPath -Force | Out-Null
    }

    # 3. Aplica a alteração (Equivalente ao RegWrite do VBS)
    Set-ItemProperty -Path $regPath -Name $regName -Value $regValue -Type DWord -ErrorAction Stop

    Write-Host "Sucesso: A chave '$regName' foi configurada para '$regValue'." -ForegroundColor Green
    Write-Host "O computador agora pode receber mensagens via MSG command." -ForegroundColor Cyan

} catch {
    Write-Error "Falha ao modificar o registro. Erro: $($_.Exception.Message)"
}