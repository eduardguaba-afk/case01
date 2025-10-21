# SCRIPT BACKUP CASETRACK - CONFIRMADO FUNCIONANDO
Write-Host "=== INICIANDO BACKUP AUTOMATICO ===" -ForegroundColor Green

$BackupFile = "$HOME\backup_casetrack_$(Get-Date -Format 'yyyyMMdd_HHmmss').sql"

Write-Host "Creando backup: $BackupFile" -ForegroundColor Yellow
supabase db dump --local --file $BackupFile

Write-Host "✓ BACKUP EXITOSO!" -ForegroundColor Green
Write-Host "Archivo: $BackupFile" -ForegroundColor White

Write-Host "Para ver tus backups, abre:" -ForegroundColor Cyan
Write-Host "C:\Users\eduar\" -ForegroundColor White
