# SCRIPT DE BACKUP CASETRACK - FUNCIONANDO
$BackupDir = "$HOME\SupabaseBackups"
$BackupFile = "$BackupDir\casetrack_backup_$(Get-Date -Format 'yyyyMMdd_HHmmss').sql"

Write-Host "=== INICIANDO BACKUP CASETRACK ===" -ForegroundColor Green
Write-Host "Hora: $(Get-Date)" -ForegroundColor Yellow

try {
    # Crear carpeta si no existe
    if (!(Test-Path $BackupDir)) {
        New-Item -ItemType Directory -Path $BackupDir -Force
        Write-Host "✓ Carpeta creada: $BackupDir" -ForegroundColor Green
    }
    
    # Hacer backup
    Write-Host "Creando backup..." -ForegroundColor Yellow
    supabase db dump --local --file $BackupFile
    
    Write-Host "✓ BACKUP EXITOSO!" -ForegroundColor Green
    Write-Host "✓ Archivo: $BackupFile" -ForegroundColor White
    
    # Mostrar ubicación fácil
    Write-Host "`n📁 PARA VER TUS BACKUPS:" -ForegroundColor Cyan
    Write-Host "Abre esta carpeta: $BackupDir" -ForegroundColor White
    
} catch {
    Write-Host "✗ ERROR: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`n=== PROCESO TERMINADO ===" -ForegroundColor Green
Write-Host "Presiona cualquier tecla para cerrar..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
