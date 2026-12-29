#Requires -Version 5.1
# =====================================================================
#  ApexTune 2026.12.7 - збалансована оптимізація Windows 11
#  Одноразові інструменти обслуговування запускаються лише вручну та можуть не мати відкату.
#  Графічне вікно: позначте потрібні твіки та натисніть «Застосувати» або «Відкат змін»
#
#  Запуск у PowerShell від імені Адміністратора:
#     Set-ExecutionPolicy -Scope Process Bypass; .\ApexTune.ps1
# =====================================================================

param([string]$JobFile, [switch]$AutoResume, [switch]$Elevated)
# прихований процес не показує вікон: помилку читає головне вікно
trap { if ($JobFile) { [Console]::Error.WriteLine("$_ $($_.InvocationInfo.PositionMessage)"); exit 1 }; Add-Type -AssemblyName PresentationFramework; [void][Windows.MessageBox]::Show("$_`n$($_.InvocationInfo.PositionMessage)", 'ApexTune'); break }
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
. (Join-Path $PSScriptRoot 'App\Core\Strings.ps1')

# ---------------------------------------------------------------------
#  Перевірка прав Адміністратора
# ---------------------------------------------------------------------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    # фоновий процес прихований: чекати на Enter тут не можна
    if ($JobFile) { [Console]::Error.WriteLine((Tr 'errAdmin')); Exit 1 }
    # запущено без прав адміністратора: просимо їх через UAC (лише один раз)
    if (-not $Elevated) {
        try {
            $relaunch = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PSCommandPath`" -Elevated"
            if ($AutoResume) { $relaunch += ' -AutoResume' }
            Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList $relaunch -ErrorAction Stop
            Exit
        } catch { }
    }
    Add-Type -AssemblyName PresentationFramework
    [void][Windows.MessageBox]::Show((Tr 'errAdmin'), 'ApexTune')
    Exit
}

# Один екземпляр GUI. Фонові завдання (-JobFile) цю перевірку пропускають.
# Третій параметр Mutex = createdNew: $true означає, що ми ПЕРШІ.
if (-not $JobFile) {
    $createdNew = $false
    $script:ApexTuneMutex = New-Object System.Threading.Mutex($false, 'Global\ApexTune_GUI', [ref]$createdNew)
    if (-not $createdNew) {
        # консоль прихована, тому Read-Host тут завис би невидимим
        Add-Type -AssemblyName PresentationFramework
        [void][Windows.MessageBox]::Show('ApexTune уже запущений. Якщо вікна не видно, завершіть процес PowerShell у диспетчері завдань або перезавантажте ПК.', 'ApexTune')
        Exit
    }
}

$AppVersion = '2026.12.7'
$script:AutoResumeSetup = [bool]$AutoResume
if ($AutoResume) {
    try { Unregister-ScheduledTask -TaskName 'ApexTune-ContinueSetup' -Confirm:$false -ErrorAction SilentlyContinue } catch {}
}
$DataDir    = Join-Path $env:ProgramData 'ApexTune'
# резервні копії, зроблені під старою назвою (WinGeHi), теж мають знаходитися
$OldDirs    = @((Join-Path $env:ProgramData 'GeHi-Optimizer'), (Join-Path $env:ProgramData 'WinGeHi'), 'C:\WinGeHi\Data\Backups',
                (Join-Path $PSScriptRoot '..\WinGeHi\Data\Backups'))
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
. (Join-Path $Root 'App\Features\AppStatus.ps1')
. (Join-Path $Root 'App\Features\Startup.ps1')
. (Join-Path $Root 'App\Features\Uninstall.ps1')
. (Join-Path $Root 'App\Features\Watch.ps1')
. (Join-Path $Root 'App\Features\Update.ps1')
. (Join-Path $Root 'App\Features\Drivers.ps1')
. (Join-Path $Root 'App\Features\Space.ps1')
. (Join-Path $Root 'App\Features\Report.ps1')
. (Join-Path $Root 'App\Features\Plan.ps1')
. (Join-Path $Root 'App\UI\Theme.ps1')
. (Join-Path $Root 'App\UI\Dialog.ps1')
. (Join-Path $Root 'App\UI\ApplyDialogs.ps1')
. (Join-Path $Root 'App\UI\UndoDialog.ps1')
. (Join-Path $Root 'App\UI\Gui.ps1')
. (Join-Path $Root 'App\UI\Progress.ps1')

if ($JobFile) { Invoke-Job $JobFile; return }

# ---------------------------------------------------------------------
#  Головний цикл
# ---------------------------------------------------------------------
# Усі інтерактивні операції запускаються з постійного головного вікна.
$script:GuiSel = $null
[void](Show-Gui)
