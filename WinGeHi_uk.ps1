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

param([string]$JobFile)
trap { Add-Type -AssemblyName PresentationFramework; [void][Windows.MessageBox]::Show("$_`n$($_.InvocationInfo.PositionMessage)", 'WinGeHi'); break }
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

# Один екземпляр GUI: запобігає двом водієм одночасно.
$alreadyRunning = $false
$script:WinGeHiMutex = New-Object System.Threading.Mutex($false, 'Global\WinGeHi_GUI', [ref]$alreadyRunning)
if ($alreadyRunning) {
    Write-Host 'WinGeHi вже відкритий.' -ForegroundColor Red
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
. (Join-Path $Root 'App\UI\Progress.ps1')

if ($JobFile) { Invoke-Job $JobFile; return }

# ---------------------------------------------------------------------
#  Головний цикл
# ---------------------------------------------------------------------
# Усі інтерактивні операції запускаються з постійного головного вікна.
# Show-Progress лишається як сумісний legacy helper, але GUI більше його не викликає.
$script:GuiSel = $null
[void](Show-Gui)
