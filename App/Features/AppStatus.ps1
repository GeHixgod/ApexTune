# Які програми з каталогу встановлені та для яких є оновлення.
# winget працює кілька секунд, тому перевірка йде в окремому прихованому процесі.

# Рядок таблиці winget: Назва  Id  Версія  [Доступна]  [Джерело]. Заголовки перекладені,
# тому спираємося лише на Id. Повертає @{ Id = доступна версія }; обрізаний Id дає '?'.
function ConvertFrom-WingetTable([string[]]$Lines, [string[]]$Ids) {
    $found = @{}
    foreach ($line in ($Lines -join "`n") -split "[`r`n]+") {
        $t = @($line.Trim() -split '\s+')
        for ($n = 1; $n -lt $t.Count; $n++) {
            $token = $t[$n]; $cut = $token.EndsWith([string][char]0x2026)
            $id = if ($cut) {
                $part = $token.TrimEnd([char]0x2026)
                if ($part.Length -ge 5) { $Ids | Where-Object { $_.StartsWith($part, [StringComparison]::OrdinalIgnoreCase) } }
            } else { $Ids | Where-Object { $_ -eq $token } }
            if (-not $id) { continue }
            if ($cut) { foreach ($i in $id) { if (-not $found[$i]) { $found[$i] = '?' } }; break }
            $rest = @($t | Select-Object -Skip ($n + 1) | Where-Object { $_ -notin '<', '>' })
            if ($rest.Count -and $rest[-1] -in 'winget', 'msstore') { $rest = @($rest | Select-Object -SkipLast 1) }
            if ($rest.Count -ge 2) { $found[$id] = $rest[-1] }
            break
        }
    }
    return $found
}

function ConvertTo-AppVersion([string]$Text) {
    if ($Text -match '\d+(\.\d+){1,3}') { return [version]$Matches[0] }
    return $null
}

function Get-AppStatus {
    $status = @{}
    $winget = Get-WingetPath
    $exported = $false
    $ids = @($script:AppList | Where-Object { $_.Id -notlike 'web:*' } | ForEach-Object { $_.Id })
    if ($winget) {
        # export дає JSON, який не залежить від мови Windows
        $json = Join-Path $env:TEMP ('ApexTune_export_' + [guid]::NewGuid().ToString('N') + '.json')
        try {
            $null = & $winget export -o $json --source winget --include-versions --accept-source-agreements 2>$null
            $data = Get-Content -LiteralPath $json -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
            foreach ($p in $data.Sources | ForEach-Object { $_.Packages }) {
                $id = $ids | Where-Object { $_ -eq $p.PackageIdentifier }
                if ($id) { $status[$id] = @{ Version = [string]$p.Version; Available = '' } }
            }
            $exported = $true
        } catch { Save-Fault 'Список програм від winget' $_ } finally { Remove-Item -LiteralPath $json -Force -ErrorAction SilentlyContinue }
        if ($status.Count) {
            $have = @($status.Keys)
            $new = ConvertFrom-WingetTable @(& $winget upgrade --accept-source-agreements 2>$null) $have
            foreach ($id in @($new.Keys)) {
                # Id у таблиці обрізано: питаємо про цю програму окремо
                if ($new[$id] -eq '?') { $new[$id] = (ConvertFrom-WingetTable @(& $winget list --id $id -e --accept-source-agreements 2>$null) @($id))[$id] }
                if ($new[$id] -and $new[$id] -ne '?') { $status[$id].Available = $new[$id] }
            }
        }
    }
    # без winget і для програм поза ним дивимося список встановлених програм Windows
    $installed = @(Get-InstalledApps)
    foreach ($app in $script:AppList) {
        $web = $app.Id -like 'web:*'
        if ($status.ContainsKey($app.Id) -or ($exported -and -not $web)) { continue }
        $hit = $installed | Where-Object { $_.DisplayName -match "^(Mozilla |Google )?$([regex]::Escape($app.Name))(\s|$)" } | Select-Object -First 1
        if (-not $hit) { continue }
        $status[$app.Id] = @{ Version = [string]$hit.DisplayVersion; Available = '' }
        if ($web) {
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
                $tag = (Invoke-RestMethod "https://api.github.com/repos/$(([uri]$app.Repo).AbsolutePath.Trim('/'))/releases/latest" -UseBasicParsing -TimeoutSec 10).tag_name
                $now = ConvertTo-AppVersion $hit.DisplayVersion; $latest = ConvertTo-AppVersion $tag
                if ($now -and $latest -and $latest -gt $now) { $status[$app.Id].Available = [string]$latest }
            } catch { }
        }
    }
    return @{ Winget = [bool]$winget; Apps = @(foreach ($id in $status.Keys) { @{ Id = $id; Version = $status[$id].Version; Available = $status[$id].Available } }) }
}

# --- частина головного вікна ---
# Відповідь із минулого разу: її видно одразу, поки winget шукає нову. Лише для показу
$AppsFile = Join-Path $Root 'Data\Apps.json'
function Show-LastApps {
    try {
        $was = [IO.File]::ReadAllText($AppsFile) | ConvertFrom-Json -ErrorAction Stop; $me = Get-PcIdentity
        if ($was.User -ne $me.User -or $was.Machine -ne $me.Machine -or -not @($was.Status.Apps).Count) { return $false }
        Update-AppCards $was.Status
        return $true
    } catch { return $false }
}

function Start-AppStatus {
    if (-not $script:AppCards -or ($script:AppScan -and -not $script:AppScan.Done)) { return }
    $file = Join-Path $env:TEMP ("ApexTune_status_{0}.xml" -f [guid]::NewGuid().ToString('N'))
    # після встановлення чи видалення на картках уже є новіший стан
    $known = if ($script:AppsShown) { $false } else { Show-LastApps }
    $script:AppsShown = $true
    $script:AppStatusText.Text = if ($known) { 'Показано стан із минулого разу. Перевіряю, чи щось змінилося…' } else { 'Перевіряю, що вже встановлено…' }
    try {
        @{ Action = 'appstatus'; GuiPid = $PID } | Export-Clixml -LiteralPath $file
        $proc = Start-Process powershell.exe -PassThru -WindowStyle Hidden -RedirectStandardOutput "$file.log" -RedirectStandardError "$file.err" -ErrorAction Stop `
            -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$(Join-Path $Root 'ApexTune.ps1')`" -JobFile `"$file`""
    } catch { Save-Fault 'Запуск перевірки встановлених програм' $_; $script:AppStatusText.Text = 'Не вдалося перевірити встановлені програми.'; return }
    $timer = New-Object Windows.Threading.DispatcherTimer
    $timer.Interval = [TimeSpan]::FromMilliseconds(500)
    $script:AppScan = @{ File = $file; Process = $proc; Timer = $timer; Started = Get-Date; Done = $false }
    $timer.Add_Tick({
        $s = $script:AppScan
        $late = ((Get-Date) - $s.Started).TotalSeconds -gt 180
        if (-not $s.Process.HasExited -and -not $late) { return }
        $s.Timer.Stop(); $s.Done = $true
        try {
            if ($late -and -not $s.Process.HasExited) { $s.Process.Kill() }
            $status = Get-Content -LiteralPath "$($s.File).json" -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
            Update-AppCards $status
            $me = Get-PcIdentity
            try { Set-FileSafely $AppsFile ([ordered]@{ User = $me.User; Machine = $me.Machine; Status = $status } | ConvertTo-Json -Depth 5) } catch { Save-Fault 'Стан програм для наступного разу' $_ }
        } catch { Save-Fault 'Перевірка встановлених програм' $_; $script:AppStatusText.Text = 'Не вдалося перевірити встановлені програми.' }
        Remove-Item -Path "$($s.File)*" -Force -ErrorAction SilentlyContinue
    })
    $timer.Start()
}

function Update-AppCards($Status) {
    $updates = 0; $have = 0
    foreach ($id in $script:AppCards.Keys) {
        $card = $script:AppCards[$id]
        $s = $Status.Apps | Where-Object { $_.Id -eq $id } | Select-Object -First 1
        $card.Pill.Visibility = if ($s) { 'Visible' } else { 'Collapsed' }
        $card.Update.Visibility = if ($s -and $s.Available) { 'Visible' } else { 'Collapsed' }
        if (-not $s) { continue }
        $have++
        $card.Pill.Text = "✓ Встановлено $($s.Version)".Trim()
        if ($s.Available) { $updates++; $card.Update.Content = "Оновити до $($s.Available)" }
    }
    $script:AppStatusText.Text = "Встановлено з каталогу: $have. Доступно оновлень: $updates."
    if (-not $Status.Winget) { $script:AppStatusText.Text += ' Без winget оновлення не перевіряються.' }
}
