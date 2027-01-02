# Готові набори твіків. Нічого не змінюється, доки людина не підтвердить список у вікні набору.
# Сюди не ставимо пункти «Обережно» і ті, що не відкочуються: це перевіряє Release.ps1.
$TweakSets = @(
    @{
        Id = 'game'; T = 'Ігровий ПК'; I = 0xE7FC
        For = 'Плавніші ігри, швидший відгук і менше зайвого у фоні. Для стаціонарного ПК.'
        K = 'GM_MODE', 'GM_HAGS', 'GM_WINDOW', 'GAMEDVR', 'MOUSEACCEL', 'ES_RESP', 'XT_STICKY', 'XT_DELAY', 'EDGE', 'FAST', 'DELIVERY', 'SND_DUCK', 'POWERPLAN', 'UI_ADS', 'UI_WIDGETS', 'BINGSEARCH', 'QL_ENDTASK'
    }
    @{
        Id = 'laptop'; T = 'Ноутбук'; I = 0xE7F8
        For = 'Менше роботи у фоні, щоб батареї вистачало надовше. Сон і яскравість лишаються звичними.'
        K = 'EDGE', 'DELIVERY', 'UI_WIDGETS', 'UI_ADS', 'BINGSEARCH', 'PR_TELEMETRY', 'PR_CEIP', 'FS', 'VS_GLASS', 'GAMEDVR', 'PW_WAKE', 'QL_ENDTASK', 'AI_CLICK', 'UI_FINISH', 'HD_RDP', 'HD_ASSIST', 'HD_SMB1', 'HD_FIREWALL'
    }
    @{
        Id = 'weak'; T = 'Слабкий ПК'; I = 0xE945
        For = 'Без анімації, прозорості й зайвих служб, більше вільного місця на диску.'
        K = 'VISUAL', 'VS_GLASS', 'FAST', 'EDGE', 'SERV', 'GAMEDVR', 'UI_WIDGETS', 'UI_ADS', 'DELIVERY', 'PR_CEIP', 'PR_TELEMETRY', 'BINGSEARCH', 'FS', 'RSTORAGE', 'FOLDERS', 'AI_CLICK', 'CL_SENSE'
    }
    @{
        Id = 'private'; T = 'Приватність'; I = 0xE72E
        For = 'Менше даних для Microsoft, без реклами, історії дій та функцій ШІ.'
        K = 'PR_ADID', 'PR_HISTORY', 'PR_TELEMETRY', 'PR_CEIP', 'PR_RECALL', 'PR_INK', 'PR_SPEECH', 'PR_SYNC', 'BINGSEARCH', 'UI_ADS', 'UI_FINISH', 'UI_COPILOT', 'AI_CLICK', 'AI_NOTEPAD', 'AI_EDGE', 'DELIVERY', 'HD_RDP', 'HD_ASSIST', 'RECENT', 'PHONE'
    }
)

# Набір автора: звичайний профіль, збережений кнопкою «Профіль», покладений як App\Catalog\Sets\GeHi.json.
# Поки файла немає або він порожній, набору у вікні теж немає
function Get-TweakSets {
    $file = Join-Path $Root 'App\Catalog\Sets\GeHi.json'
    if (Test-Path -LiteralPath $file) {
        try {
            $data = Get-Content -LiteralPath $file -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            $keys = @($data.Selected | Where-Object { $_ } | ForEach-Object { [string]$_ } | Select-Object -Unique)
            if ($data.App -eq 'ApexTune' -and $keys.Count) { @{ Id = 'gehi'; T = 'GeHi'; I = 0xE734; For = 'Власні налаштування автора ApexTune.'; K = $keys; Choices = $data.Choices } }
        } catch { Save-Fault 'Набір GeHi' $_ }
    }
    $TweakSets
}
