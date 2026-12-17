# Refresh both guides after adding or removing clips. No Git operations.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot)
$clips = @(
    'hands|Pick up an item with either hand and pass it to the other.|Подбери предмет любой рукой и переложи в другую.'
    'reload|Pull the magazine out, insert a fresh one and rack the bolt.|Вынь магазин, вставь новый и передёрни затвор.'
    'inventory|Drag items into either hand or a quick slot with a controller ray.|Перетащи предмет лучом в руку или быстрый слот.'
    'interaction|Push a door open, pull it shut and flip the light switch.|Толкни дверь, потяни её на себя и переключи свет.'
    'throw|Pull the pin with your free hand and release Grip during the throw.|Выдерни чеку свободной рукой и отпусти Grip при броске.'
    'melee|Hold the trigger and swing to strike.|Зажми триггер и сделай взмах для удара.'
    'healing|Apply a bandage and watch the treatment bar fill.|Наложи бинт и следи за полоской лечения.'
    'ragdoll|Drop to the ground, reach for a surface and get back up.|Упади, схватись за опору и встань.'
    'vip|Follow the marker, dial the number and hold the phone trigger to call.|Найди точку, набери номер и удерживай триггер для звонка.'
)
$start = '<!-- demos:start -->'
$end = '<!-- demos:end -->'
foreach ($file in 'README.md','Управление.md') {
    $path = Join-Path $root $file
    $text = [IO.File]::ReadAllText($path).Replace("`r`n","`n")
    $from = $text.IndexOf($start)
    $to = $text.IndexOf($end)
    if ($from -lt 0 -or $to -lt $from) { throw "Missing demo markers in $file" }
    $en = $file -eq 'README.md'
    $rows = @()
    foreach ($entry in $clips) {
        $id,$english,$russian = $entry.Split('|')
        if (!(Test-Path -LiteralPath (Join-Path $PSScriptRoot "$id.gif") -PathType Leaf)) { continue }
        $caption = if ($en) { $english } else { $russian }
        $rows += "<img src=""assets/demos/$id.gif"" width=""380"" alt=""$caption""><br>$caption"
    }
    $block = @($start)
    if ($rows.Count) {
        $heading = if ($en) { '## Gameplay' } else { '## Игровые механики' }
        $block += @('', $heading, '')
        if ($rows.Count -gt 1) {
            $block += @('| | |','|:---|:---|')
            for ($i=0; $i+1 -lt $rows.Count; $i+=2) {
                $block += "| $($rows[$i]) | $($rows[$i+1]) |"
            }
        }
        if ($rows.Count % 2) { $block += @('', $rows[-1]) }
        $block += ''
    }
    $new = $text.Substring(0,$from) + ($block -join "`n") + "`n" + $text.Substring($to)
    if ($new -cne $text) { [IO.File]::WriteAllText($path,$new,[Text.UTF8Encoding]::new($false)) }
    Write-Output "$file - $($rows.Count) clips"
}
