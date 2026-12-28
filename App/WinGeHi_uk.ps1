#Requires -Version 5.1
# =====================================================================
#  WinGeHi 0.7 (UA) - збалансована оптимізація Windows 11
#  0.6: ігрові налаштування, керування автозавантаженням через Windows Settings, розширене очищення кешу.
#  Одноразові інструменти обслуговування запускаються лише вручну та можуть не мати відкату.
#  Графічне вікно: позначте потрібні твіки та натисніть «Застосувати» або «Відкат змін»
#
#  Запуск у PowerShell від імені Адміністратора:
#     Set-ExecutionPolicy -Scope Process Bypass; .\WinGeHi_uk.ps1
# =====================================================================

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
. (Join-Path $PSScriptRoot 'App\Core\Strings.ps1')

# ---------------------------------------------------------------------
#  Перевірка прав Адміністратора
# ---------------------------------------------------------------------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Host (Tr 'errAdmin') -ForegroundColor Red
    Read-Host (Tr 'pressEnter') | Out-Null
    Exit
}

$DataDir    = Join-Path $env:ProgramData 'WinGeHi'
$OldDirs    = @((Join-Path $env:ProgramData 'GeHi-Optimizer'))
$Root       = if ($PSScriptRoot) { $PSScriptRoot } else { $DataDir }
$BackupRoot = Join-Path $Root 'Data\Backups'
$LogDir     = Join-Path $Root 'Data\Logs'
$ReportDir  = Join-Path $Root 'Data\Reports'
$null = New-Item -ItemType Directory -Path $BackupRoot, $LogDir, $ReportDir -Force
$SearchDirs = @($BackupRoot, $Root, $DataDir) + $OldDirs | Select-Object -Unique

$script:GuidRx = '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}'
$script:Scan = $false; $script:Pending = 0; $script:Skipped = 0
$script:RunDone = $false; $script:RecallOn = $false

. (Join-Path $Root 'App\Core\Common.ps1')
. (Join-Path $Root 'App\Tweaks\Blocks.ps1')
. (Join-Path $Root 'App\Tweaks\Items.ps1')
. (Join-Path $Root 'App\Tweaks\Split.ps1')
. (Join-Path $Root 'App\Features\Optimize.ps1')
. (Join-Path $Root 'App\Features\Undo.ps1')
. (Join-Path $Root 'App\Features\Setup.ps1')
. (Join-Path $Root 'App\Features\Uac.ps1')
. (Join-Path $Root 'App\Features\Programs.ps1')
. (Join-Path $Root 'App\UI\Gui.ps1')

# ---------------------------------------------------------------------
#  Головний цикл
# ---------------------------------------------------------------------
while ($true) {
    $script:RunDone = $false
    $script:GuiSel = $null
    $action = Show-Gui
    if ($action -eq 'exit') { break }
    $script:OnSetup = ($action -eq 'setup')
    if ($action -eq 'setup') { Invoke-Setup $script:SetupKeys; continue }
    if ($action -eq 'install') { Install-Apps $script:InstallIds; $script:ReturnPage = 'apps'; continue }
    if ($action -eq 'uninstall') { Uninstall-App $script:UninstallTarget; $script:ReturnPage = 'remove'; continue }
    if ($action -eq 'apply') {
        if ($script:GuiRevert) { Invoke-Revert $script:GuiRevert }
        # only reverting: do not run the base tweaks again
        if ($script:GuiSel -or -not $script:GuiRevert) { Invoke-Optimize }
    } else { Invoke-Restore }
    if ($script:RunDone -and -not (Ask-Finish)) { break }
}
