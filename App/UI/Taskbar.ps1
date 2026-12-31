# Значок на панелі завдань: хід роботи поверх нього й блимання, коли робота скінчилася, а людина в іншому вікні

# $State: Normal (зелена смуга), Paused (жовта), Error (червона), None (немає)
function Set-TaskbarBar($Window, [string]$State, [double]$Share = 0) {
    try {
        if (-not $Window.TaskbarItemInfo) { $Window.TaskbarItemInfo = New-Object Windows.Shell.TaskbarItemInfo }
        $bar = $Window.TaskbarItemInfo
        if ([string]$bar.ProgressState -ne $State) { $bar.ProgressState = $State }
        # дрібніших змін на значку не видно
        if ([Math]::Abs($bar.ProgressValue - $Share) -ge 0.005) { $bar.ProgressValue = $Share }
    } catch { }
}

# Чи людина зараз у вікні ApexTune або в одному з його діалогів
function Test-WindowInUse($Window) { [bool]@(@($Window) + @($Window.OwnedWindows) | Where-Object { $_ -and $_.IsActive }).Count }

# Блимає лише значок і лише доти, доки вікно не відкриють. $Stop: припинити
function Start-TaskbarFlash($Window, [switch]$Stop) {
    try {
        if (-not $Stop -and (Test-WindowInUse $Window)) { return $false }
        $api = New-NativeType 'Flash' @(, @('user32.dll', 'FlashWindowEx', [int], @([IntPtr])))
        $m = [Runtime.InteropServices.Marshal]; $word = [IntPtr]::Size; $size = if ($word -eq 8) { 32 } else { 20 }
        $box = $m::AllocHGlobal($size)
        try {
            for ($n = 0; $n -lt $size; $n += 4) { $m::WriteInt32($box, $n, 0) }
            $m::WriteInt32($box, 0, $size)
            $m::WriteIntPtr($box, $word, (New-Object Windows.Interop.WindowInteropHelper($Window)).Handle)
            # 2: значок, 12: до переходу у вікно
            $m::WriteInt32($box, 2 * $word, $(if ($Stop) { 0 } else { 14 })); $m::WriteInt32($box, 2 * $word + 4, $(if ($Stop) { 0 } else { 5 }))
            [void]$api::FlashWindowEx($box)
        } finally { $m::FreeHGlobal($box) }
        return $true
    } catch { return $false }
}
