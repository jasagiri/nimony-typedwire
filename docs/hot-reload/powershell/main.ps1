# The part of the program that is never replaced. It evaluates shop.ps1 again when the file is
# replaced; the loop is not told.
. ./shop.ps1
$global:cart = New-Cart
$global:count = 0
$watcher = [IO.FileSystemWatcher]::new($PWD.Path)
$null = Register-ObjectEvent $watcher Renamed -Action {
    if ($Event.SourceEventArgs.Name -ne 'shop.ps1') { return }
    try { . $Event.SourceEventArgs.FullPath; 'loaded' >> loads }
    catch { "refused: $_" >> loads }
}
$watcher.EnableRaisingEvents = $true
Invoke-Loop
