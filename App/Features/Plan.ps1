# Перегляд змін: ті самі блоки твіків у режимі перевірки, але зі списком старих і нових значень

function Format-PlanValue($Value) {
    if ($null -eq $Value -or [string]$Value -in '', '<absent>') { return 'немає' }
    $text = @($Value) -join ','
    if ($text.Length -gt 60) { $text = $text.Substring(0, 57) + '...' }
    return $text
}

function Add-Plan([string]$Text) { if ($null -ne $script:Plan) { [void]$script:Plan.Add($Text) } }

function Get-ChangePlan([string[]]$Keys, [string[]]$Apps) {
    foreach ($i in $Items | Where-Object { $_.K -in $Keys }) {
        $lines = @()
        if ($i.K -eq 'APPS' -and $Apps) {
            $lines = @($Apps | ForEach-Object { "видалити: $($BundledApps[$_])" })
        } else {
            $script:Plan = New-Object Collections.ArrayList
            $script:Scan = $true
            try { $null = & $Blocks[$i.K] } catch { } finally { $script:Scan = $false; $lines = @($script:Plan); $script:Plan = $null }
        }
        # дії без значень у реєстрі (очищення, перевірки) описані словами
        if (-not $lines.Count) { $about = $i.Desc -replace '^Що робить:\s*', ''; $lines = @($about.Substring(0, 1).ToUpper() + $about.Substring(1)) }
        [pscustomobject]@{ Title = $i.Q; Lines = $lines; Undo = $false }
    }
}

function Get-RevertPlan([string[]]$Keys) {
    if (-not $Keys) { return }
    $found = [ordered]@{}
    # від нових копій до старих: останнє слово за найстарішим значенням, як і в самому відкаті
    foreach ($journal in Get-UndoJournals) {
        $rows = @(Import-Csv -LiteralPath $journal -Encoding UTF8)
        [array]::Reverse($rows)
        foreach ($r in $rows) {
            $key = Get-ItemKey $r
            if (-not $r.Item -or $key -notin $Keys) { continue }
            if (-not $found.Contains($key)) { $found[$key] = [ordered]@{} }
            $found[$key]["$($r.Type)|$($r.Target)|$($r.Name)"] = $r
        }
    }
    foreach ($key in $found.Keys) {
        $lines = foreach ($r in $found[$key].Values) {
            switch ($r.Type) {
                'reg'     { "$($r.Target)\$($r.Name): $(Format-PlanValue (Get-RegValue $r.Target $r.Name)) → $(Format-PlanValue $r.Old)" }
                'service' { "служба $($r.Target) → $($r.Old)" }
                'task'    { "завдання $($r.Name) → увімкнено" }
                'regkey'  { "видалити ключ $($r.Target)" }
                default   { 'повернути попередній стан' }
            }
        }
        [pscustomobject]@{ Title = Tr "q_$key"; Lines = @($lines); Undo = $true }
    }
}
