# Що Microsoft Defender надсилає до Microsoft. Сам захист не вимикаємо, «Захист від підробки» не обходимо:
# після кожної зміни перечитуємо значення й кажемо правду, якщо Windows його не прийняла.
$DefenderData = @{
    mp_samples = @{ Reg = 'SubmitSamplesConsent'; Name = 'SubmitSamplesConsent'; Off = 2 }
    mp_cloud   = @{ Reg = 'SpyNetReporting';      Name = 'MAPSReporting';        Off = 0 }
}

# Швидка перевірка за реєстром; політика важливіша за звичайне налаштування
function Test-DefenderOff([string]$Id) {
    foreach ($k in 'HKLM:\SOFTWARE\Policies\Microsoft\Windows Defender\Spynet', 'HKLM:\SOFTWARE\Microsoft\Windows Defender\Spynet') {
        $v = Get-RegValue $k $DefenderData[$Id].Reg
        if ($null -ne $v) { return [int]$v -eq $DefenderData[$Id].Off }
    }
    return $false
}

function Test-DefenderRuns { [string](Get-Service -Name WinDefend -ErrorAction SilentlyContinue).Status -eq 'Running' }

# Значення від самого Defender
function Get-DefenderValue([string]$Id) {
    try { return [string][int](Get-MpPreference -ErrorAction Stop).($DefenderData[$Id].Name) } catch { return '<unknown>' }
}

function Set-DefenderValue([string]$Id, [int]$Value) {
    $a = @{ $DefenderData[$Id].Name = $Value; Force = $true; ErrorAction = 'Stop' }
    Set-MpPreference @a
}

function Set-DefenderOff([string]$Id) {
    $off = [string]$DefenderData[$Id].Off; $was = Get-DefenderValue $Id
    if ($was -eq '<unknown>') { throw 'Microsoft Defender не відповідає. Можливо, замість нього працює інший антивірус.' }
    if ($was -eq $off) { $script:Skipped++; return }
    Add-Undo 'action' $Id '' '' $was $off
    $why = ''
    try { Set-DefenderValue $Id $off } catch { $why = $_.Exception.Message }
    for ($n = 0; $n -lt 6 -and ($now = Get-DefenderValue $Id) -ne $off -and -not $why; $n++) { Start-Sleep -Milliseconds 500 }
    if ($now -eq $off) { Log "Defender: $(Get-UndoLabel ([pscustomobject]@{ Type = 'action'; Target = $Id })) → $(Format-UndoValue ([pscustomobject]@{ Type = 'action'; Target = $Id }) $off)"; return }
    # нічого не змінилося: у відкаті такому запису робити нічого
    try {
        $rows = @(Import-Csv -LiteralPath $script:UndoPath -Encoding UTF8)
        $rows[-1].Undone = (Get-Date).ToString('s')
        Set-FileSafely $script:UndoPath ((@($rows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n")
    } catch { Save-Fault 'Журнал відкату' $_ }
    $guard = try { [bool](Get-MpComputerStatus -ErrorAction Stop).IsTamperProtected } catch { $false }
    if ($guard) { Log 'Нічого не змінено: це не дозволяє «Захист від підробки» Windows. ApexTune його не обходить. Змінити можна вручну: «Безпека Windows» → «Захист від вірусів і загроз» → «Керування параметрами».' 'Red' }
    else { Log "Нічого не змінено: Windows не прийняла нове значення.$(if ($why) { " $why" })" 'Red' }
}
