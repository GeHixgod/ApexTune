# Пакет Windows AI (CoreAI) і сторінка «Компоненти ШІ» у «Параметрах»
$CoreAIName = 'MicrosoftWindows.Client.CoreAI'

# Швидка перевірка за реєстром: лише поточний обліковий запис
function Test-CoreAI {
    [bool]@(Get-ChildItem -LiteralPath 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\Repository\Packages' -ErrorAction SilentlyContinue |
        Where-Object { $_.PSChildName -like "${CoreAIName}_*" }).Count
}

function Remove-CoreAI {
    $list = @(Get-AppxPackage -Name $CoreAIName -ErrorAction Stop)
    if (-not $list.Count) { Log '  Пакета вже немає.' 'DarkGray'; return }
    $base = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\EndOfLife\$([Security.Principal.WindowsIdentity]::GetCurrent().User.Value)"
    foreach ($p in $list) {
        # Windows видаляє системний пакет, лише коли його позначено застарілим. Позначку потім прибираємо, щоб не заважала оновленням.
        # Спосіб узято з WinUtil (MIT): https://github.com/ChrisTitusTech/winutil
        $mark = "$base\$($p.PackageFullName)"; $made = -not (Test-Path -LiteralPath $mark)
        try {
            if ($made) { $null = New-Item -Path $mark -Force -ErrorAction Stop }
            Log "  Видаляю: $($p.PackageFullName)..."
            Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop
        } finally { if ($made) { Remove-Item -LiteralPath $mark -Force -ErrorAction SilentlyContinue } }
    }
    if (@(Get-AppxPackage -Name $CoreAIName -ErrorAction SilentlyContinue).Count) { Log 'Windows не дала видалити пакет CoreAI.' 'Red'; return }
    $script:StepInfo = 'Пакет CoreAI видалено.'
    Log "  $script:StepInfo" 'Green'
}

# Правило видимості сторінок «Параметрів» разом із тим, що там уже було
function Get-AIPageRule([string]$Now) {
    $kind, $pages = $Now -split ':', 2
    $pages = @("$pages" -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if ($kind.Trim() -eq 'showonly') {
        $left = @($pages | Where-Object { $_ -ne 'aicomponents' })
        if ($left.Count -eq $pages.Count -or -not $left.Count) { return $Now }
        return "showonly:$($left -join ';')"
    }
    if ($kind.Trim() -eq 'hide') { if ('aicomponents' -in $pages) { return $Now } } else { $pages = @() }
    return "hide:$(@($pages + 'aicomponents') -join ';')"
}
