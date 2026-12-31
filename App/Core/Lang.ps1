# Мови інтерфейсу. Тексти в коді написані українською і водночас є ключами словника:
# для іншої мови кожен рядок під час запуску замінюється перекладом з App\Lang\<код>.json.
# Щоб додати мову, потрібні рядок у $Languages і новий файл словника. Рядок без перекладу лишається українським.
$Languages = [ordered]@{
    uk = @{ Name = 'Українська'; Mark = 'UA' }
    en = @{ Name = 'English';    Mark = 'EN' }
}

# Збої, які програму не зупиняють, але пояснюють, чому щось не спрацювало: Data\Logs\errors.txt.
# Той самий збій за один запуск записуємо раз. $Why: помилка PowerShell або текст
$script:FaultFile = Join-Path (Split-Path (Split-Path $PSScriptRoot)) 'Data\Logs\errors.txt'
$script:Faults = @{}
function Save-Fault([string]$What, $Why) {
    try {
        $text = if ($Why -is [Management.Automation.ErrorRecord]) {
            $at = $Why.InvocationInfo
            "$($Why.Exception.GetBaseException().Message)$(if ($at -and $at.ScriptName) { " ($([IO.Path]::GetFileName($at.ScriptName)):$($at.ScriptLineNumber))" })"
        } else { [string]$Why }
        $text = "${What}: $text" -replace '\s*[\r\n]+\s*', ' '
        if ($script:Faults[$text]) { return }
        $script:Faults[$text] = $true
        $null = [IO.Directory]::CreateDirectory((Split-Path $script:FaultFile))
        # старі записи нікому не потрібні: файл не має рости без кінця
        if ([IO.File]::Exists($script:FaultFile) -and (New-Object IO.FileInfo($script:FaultFile)).Length -gt 200KB) { [IO.File]::Delete($script:FaultFile) }
        [IO.File]::AppendAllText($script:FaultFile, "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $text`r`n", [Text.Encoding]::UTF8)
    } catch { }
}

# Збережений вибір; без нього українська для тих, хто вже користувався ApexTune або має українську Windows
function Get-AppLanguage([string]$Base) {
    $saved = try { [IO.File]::ReadAllText((Join-Path $Base 'Data\Language.txt')).Trim() } catch { '' }
    if ($saved -and $Languages.Contains($saved)) { return $saved }
    if (Test-Path -LiteralPath (Join-Path $Base 'Data\State.json')) { return 'uk' }
    $system = (Get-UICulture).TwoLetterISOLanguageName
    if ($Languages.Contains($system)) { return $system }
    return 'en'
}

function Save-AppLanguage([string]$Base, [string]$Code) {
    try {
        $null = [IO.Directory]::CreateDirectory((Join-Path $Base 'Data'))
        [IO.File]::WriteAllText((Join-Path $Base 'Data\Language.txt'), $Code)
    } catch { }
}

function Get-TextMark([string]$Text) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($Text))).Replace('-', '').Substring(0, 32) } finally { $sha.Dispose() }
}

function Set-AppLanguage([string]$Base, [string]$Code) {
    $script:Language = $Code; $script:Phrases = $null; $script:PhraseMark = ''; $script:PhraseCache = Join-Path $Base "Data\Cache\$Code"
    if ($Code -eq 'uk') { return }
    $all = New-Object 'Collections.Generic.Dictionary[string,string]' ([StringComparer]::Ordinal)
    try {
        $json = [IO.File]::ReadAllText((Join-Path $Base "App\Lang\$Code.json"), [Text.Encoding]::UTF8)
        $list = $json | ConvertFrom-Json
        foreach ($pair in $list) { $all[[string]$pair[0]] = [string]$pair[1] }
        $script:Phrases = $all
        $script:PhraseMark = Get-TextMark ($json + [IO.File]::ReadAllText($PSCommandPath))
    } catch { $script:Language = 'uk'; Save-Fault 'Словник / Dictionary' $_ }
}

# Переклад готового тексту, якого немає в коді (каталог програм)
function Get-Phrase([string]$Text) {
    if ($script:Phrases -and $script:Phrases.ContainsKey($Text)) { return $script:Phrases[$Text] }
    return $Text
}

# Що виконувати через крапку: сам файл або його переклад.
# Переклад робиться один раз і лежить у Data\Cache; після зміни коду чи словника він робиться знову.
function Import-AppFile([string]$Path) {
    if (-not $script:Phrases) { return $Path }
    try {
        $code = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
        $name = [IO.Path]::GetFileNameWithoutExtension($Path)
        $ready = Join-Path $script:PhraseCache "$name.$(Get-TextMark ($code + $script:PhraseMark)).ps1"
        if ([IO.File]::Exists($ready)) { return $ready }
        $tokens = $null; $errors = $null
        $null = [Management.Automation.Language.Parser]::ParseInput($code, [ref]$tokens, [ref]$errors)
        $out = New-Object Text.StringBuilder; $at = 0
        foreach ($t in $tokens) {
            if ($t -isnot [Management.Automation.Language.StringToken] -or $t.Text -notmatch '[\u0400-\u04FF]') { continue }
            $new = switch ([string]$t.Kind) {
                'StringLiteral' {
                    if ($script:Phrases.ContainsKey($t.Value)) { "'" + ($script:Phrases[$t.Value] -replace "(['\u2018-\u201B])", '$1$1') + "'" }
                }
                'StringExpandable' {
                    $raw = $t.Text.Substring(1, $t.Text.Length - 2)
                    # фігурні лапки PowerShell вважає кінцем рядка, тому екрануємо їх
                    if ($script:Phrases.ContainsKey($raw)) { '"' + ($script:Phrases[$raw] -replace '(?<!`)([\u201C-\u201E])', '`$1') + '"' }
                }
                'HereStringLiteral' {
                    # розмітка вікна: перекладаємо значення атрибутів
                    $marks = [regex]::Matches($t.Text, '"([^"<>\r\n]*[\u0400-\u04FF][^"<>\r\n]*)"'); $text = $t.Text
                    for ($n = $marks.Count - 1; $n -ge 0; $n--) {
                        $g = $marks[$n].Groups[1]
                        if ($script:Phrases.ContainsKey($g.Value)) { $text = $text.Remove($g.Index, $g.Length).Insert($g.Index, $script:Phrases[$g.Value]) }
                    }
                    $text
                }
            }
            if ($null -eq $new) { continue }
            [void]$out.Append($code, $at, $t.Extent.StartOffset - $at).Append($new)
            $at = $t.Extent.EndOffset
        }
        [void]$out.Append($code, $at, $code.Length - $at)
        $made = [scriptblock]::Create($out.ToString())
        try {
            $null = [IO.Directory]::CreateDirectory($script:PhraseCache)
            $part = "$ready.$PID.tmp"
            [IO.File]::WriteAllText($part, $out.ToString(), (New-Object Text.UTF8Encoding($true)))
            foreach ($old in [IO.Directory]::GetFiles($script:PhraseCache, "$name.*.ps1")) { [IO.File]::Delete($old) }
            [IO.File]::Move($part, $ready)
        } catch { Save-Fault "Кеш перекладу / Translation cache, $name" $_ }
        return $made
    } catch { Save-Fault "Переклад / Translation, $([IO.Path]::GetFileName($Path))" $_; return $Path }
}
