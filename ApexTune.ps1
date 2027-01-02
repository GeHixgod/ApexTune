#Requires -Version 5.1
# =====================================================================
#  ApexTune 2027.1.3 - збалансована оптимізація Windows 11
#  Одноразові інструменти обслуговування запускаються лише вручну та можуть не мати відкату.
#  Графічне вікно: позначте потрібні твіки та натисніть «Застосувати» або «Історію змін»
#
#  Запуск у PowerShell від імені Адміністратора:
#     Set-ExecutionPolicy -Scope Process Bypass; .\ApexTune.ps1
# =====================================================================

param([string]$JobFile, [switch]$AutoResume, [switch]$Elevated)
# прихований процес не показує вікон: помилку читає головне вікно
trap { if ($JobFile) { [Console]::Error.WriteLine("$_ $($_.InvocationInfo.PositionMessage)"); exit 1 }; Add-Type -AssemblyName PresentationFramework; [void][Windows.MessageBox]::Show("$_`n$($_.InvocationInfo.PositionMessage)", 'ApexTune'); break }
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
. (Join-Path $PSScriptRoot 'App\Core\Lang.ps1')
Set-AppLanguage $PSScriptRoot (Get-AppLanguage $PSScriptRoot)
$textFile = 'App\Core\Strings.ps1'
. (Import-AppFile (Join-Path $PSScriptRoot $textFile))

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
        [void][Windows.MessageBox]::Show((Tr 'alreadyOn'), 'ApexTune')
        Exit
    }
}

# четверте число означає виправлення тієї самої версії: вікно його не показує
$AppVersion = '2027.1.2'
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
$script:RunDone = $false

# тексти з $textFile уже підключено вище; знову вони потрібні лише іншою мовою
$appFiles = @(
    'App\Core\Common.ps1'
    'App\Tweaks\Blocks.ps1'
    'App\Tweaks\Items.ps1'
    'App\Tweaks\Split.ps1'
    'App\Tweaks\Cards.ps1'
    'App\Tweaks\Sets.ps1'
    'App\Features\Optimize.ps1'
    'App\Features\Undo.ps1'
    'App\Features\Details.ps1'
    'App\Features\RegPreview.ps1'
    'App\Features\RegUndo.ps1'
    'App\Features\Jobs.ps1'
    'App\Features\PcNotes.ps1'
    'App\Features\Compare.ps1'
    'App\Features\LastState.ps1'
    'App\Features\Timing.ps1'
    'App\Features\Setup.ps1'
    'App\Features\Edge.ps1'
    'App\Features\WindowsAI.ps1'
    'App\Features\Defender.ps1'
    'App\Features\AppData.ps1'
    'App\Features\Crash.ps1'
    'App\Features\Uac.ps1'
    'App\Features\Programs.ps1'
    'App\Features\AppStatus.ps1'
    'App\Features\Startup.ps1'
    'App\Features\Uninstall.ps1'
    'App\Features\Watch.ps1'
    'App\Features\Repair.ps1'
    'App\Features\Update.ps1'
    'App\Features\Drivers.ps1'
    'App\Features\Space.ps1'
    'App\Features\Cleanup.ps1'
    'App\Features\Report.ps1'
    'App\UI\Theme.ps1'
    'App\UI\Dialog.ps1'
    'App\UI\Taskbar.ps1'
    'App\UI\ApplyDialogs.ps1'
    'App\UI\UndoDialog.ps1'
    'App\UI\ViewDialog.ps1'
    'App\UI\CompareDialog.ps1'
    'App\UI\HelpPage.ps1'
    'App\UI\Gui.ps1'
    'App\UI\Progress.ps1'
)
# прихований процес вікон не показує: їхній код йому не потрібен, а читається він найдовше
if ($JobFile) { $appFiles = @($appFiles | Where-Object { $_ -notmatch '\\(Gui|Sets|HelpPage|ApplyDialogs|UndoDialog|ViewDialog|CompareDialog|Taskbar|LastState|Timing|Crash)\.ps1$' }) }
# перевірка встановлених програм іде щоразу з розділом «Програми» й решти коду не потребує
if ($JobFile -like '*ApexTune_status_*') { $appFiles = @($appFiles | Where-Object { $_ -match '\\(Common|Jobs|Programs|AppStatus|Uninstall|Progress)\.ps1$' }) }

# Усі операції запускаються з головного вікна. Після зміни мови код завантажується ще раз і вікно відкривається знову.
$script:Carry = $null
do {
    $script:NextLanguage = ''
    foreach ($appFile in $appFiles) { . (Import-AppFile (Join-Path $Root $appFile)) }
    if ($JobFile) { Invoke-Job $JobFile; return }
    if (-not $script:Carry) { Save-AppLanguage $Root $script:Language }
    $script:GuiSel = $null
    [void](Show-Gui)
    if ($script:NextLanguage) { Save-AppLanguage $Root $script:NextLanguage; Set-AppLanguage $Root $script:NextLanguage; . (Import-AppFile (Join-Path $Root $textFile)) }
} while ($script:NextLanguage)
