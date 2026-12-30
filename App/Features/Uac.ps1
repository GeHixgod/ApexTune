# ---------------------------------------------------------------------
#  Рівень сповіщень UAC (ті самі чотири положення, що й у повзунку Windows)
# ---------------------------------------------------------------------
$UacKey = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System'
$UacLevels = @(
    @{ Admin = 2; Desk = 1; T = 'Завжди сповіщати'; D = 'Найсуворіший: запит і від програм, і коли ви самі змінюєте налаштування.' },
    @{ Admin = 5; Desk = 1; T = 'Лише коли програми вносять зміни (за замовчуванням)'; D = 'Рекомендовано для більшості.' },
    @{ Admin = 5; Desk = 0; T = 'Те саме, але без затемнення екрана'; D = 'Трохи слабший захист: вікно запиту не ізольоване від інших програм.' },
    @{ Admin = 0; Desk = 0; T = 'Ніколи не сповіщати'; D = 'Небезпечно: програми отримують права адміністратора без запиту.' }
)

function Get-UacLevel {
    $a = Get-RegValue $UacKey 'ConsentPromptBehaviorAdmin'
    $d = Get-RegValue $UacKey 'PromptOnSecureDesktop'
    for ($n = 0; $n -lt $UacLevels.Count; $n++) {
        if ($UacLevels[$n].Admin -eq $a -and $UacLevels[$n].Desk -eq $d) { return $n }
    }
    return -1
}

function Set-UacLevel([int]$Index) {
    $dir = Join-Path $BackupRoot "Backup_$(Get-Date -Format 'yyyyMMdd_HHmmss')_uac"
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
    $script:UndoPath = Join-Path $dir 'undo.csv'
    $script:CurrentItem = 'UAC'; $script:Results = @()
    Save-UndoRun $dir $false
    try {
        Set-Reg $UacKey 'ConsentPromptBehaviorAdmin' $UacLevels[$Index].Admin
        Set-Reg $UacKey 'PromptOnSecureDesktop' $UacLevels[$Index].Desk
        Save-UndoRun $dir $true
    } finally { $script:CurrentItem = '' }
}

