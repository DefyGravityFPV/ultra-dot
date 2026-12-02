$UltraDotLauncher = 'SCRIPTS/TOOLS/Ultra Dot.lua'

function Get-UltraDotPayload([string]$CheckoutRoot) {
    $effects = 'start', 'pack', 'shield', 'slow', 'gravwarn', 'gravity', 'level', 'break', 'hit', 'life', 'bomb', 'over'
    $files = [ordered]@{}
    foreach ($effect in $effects) {
        $path = "SCRIPTS/UltraDot/sfx/$effect.wav"
        $files[$path] = $path
    }
    foreach ($scene in 'title', 'signal-lost', 'rf-hold') {
        for ($top = 0; $top -lt 160; $top += 16) {
            $path = "SCRIPTS/UltraDot/${scene}_band_$top.bmp"
            $files[$path] = $path
        }
    }
    $locales = 'cn', 'cz', 'da', 'de', 'es', 'fi', 'fr', 'hu', 'it', 'jp', 'ko', 'nl', 'pl', 'pt', 'ru', 'se', 'sk', 'tw', 'ua'
    foreach ($locale in $locales) {
        $path = "SCRIPTS/UltraDot/locales/$locale.lua"
        $files[$path] = $path
    }
    foreach ($locale in 'cn', 'jp', 'ko', 'ru', 'tw', 'ua') {
        foreach ($size in 10, 13) {
            $path = "SCRIPTS/UltraDot/locales/$locale-$size.lua"
            $files[$path] = $path
        }
    }
    $files['SCRIPTS/UltraDot/locales/FONT-NOTICE.txt'] = 'SCRIPTS/UltraDot/locales/FONT-NOTICE.txt'
    $files['SCRIPTS/UltraDot/scores.lua'] = 'SCRIPTS/UltraDot/scores.lua'
    $files['SCRIPTS/UltraDot/LICENSE.txt'] = 'LICENSE'
    $files['SCRIPTS/UltraDot/LICENSE-MIT.txt'] = 'LICENSE-MIT'
    $files[$UltraDotLauncher] = $UltraDotLauncher
    foreach ($item in $files.GetEnumerator()) {
        $file = Get-Item -LiteralPath (Join-Path $CheckoutRoot $item.Value)
        if ($file -isnot [IO.FileInfo]) { throw "Expected the package file $($item.Value)." }
        [pscustomobject]@{
            RelativePath = $item.Key
            Source = $file.FullName
            Hash = (Get-FileHash -LiteralPath $file.FullName).Hash
        }
    }
}
