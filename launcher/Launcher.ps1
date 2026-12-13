param([switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, System.Windows.Forms
$root = $PSScriptRoot
$configPath = Join-Path $root 'launcher-settings.json'
[xml]$xaml = Get-Content -LiteralPath (Join-Path $root 'Interface.xaml') -Raw -Encoding UTF8
$window = [Windows.Markup.XamlReader]::Load([Xml.XmlNodeReader]::new($xaml))
$ui = @{}
'Game','Data','Cache','FG','Cap','Console','Selective','Adaptive','ShowFps','Status','BrowseGame','BrowseData','BrowseCache','Launch','Save','Logs' | ForEach-Object { $ui[$_] = $window.FindName($_) }
$ui.Game.Text = ''
$ui.Data.Text = Join-Path $root 'user-data'
$ui.Cache.Text = Join-Path $root 'cache'
@('Off','2x','3x','4x') | ForEach-Object { [void]$ui.FG.Items.Add($_) }
@(20,30,40,60) | ForEach-Object { [void]$ui.Cap.Items.Add($_) }
@('series-x','series-s') | ForEach-Object { [void]$ui.Console.Items.Add($_) }
$ui.FG.SelectedIndex=0; $ui.Cap.SelectedIndex=1; $ui.Console.SelectedIndex=0
if (Test-Path -LiteralPath $configPath) {
 try {
  $cfg = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
  $ui.Game.Text=$cfg.game; $ui.Data.Text=$cfg.data; $ui.Cache.Text=$cfg.cache
  $ui.FG.SelectedIndex=[int]$cfg.fg; $ui.Cap.SelectedItem=[int]$cfg.cap
  $ui.Console.SelectedItem=[string]$cfg.console; $ui.Adaptive.IsChecked=[bool]$cfg.adaptive
  if ($cfg.PSObject.Properties.Name -contains 'showFps') {$ui.ShowFps.IsChecked=[bool]$cfg.showFps}
  if ($cfg.PSObject.Properties.Name -contains 'selective') {$ui.Selective.IsChecked=[bool]$cfg.selective}
 } catch { $ui.Status.Text='Could not load saved settings. Check the paths.' }
}
function Save-Settings {
 if (-not (Test-Path -LiteralPath $ui.Game.Text -PathType Leaf)) { throw 'Select an existing game executable.' }
 foreach ($field in @('Data','Cache')) {
  if ([string]::IsNullOrWhiteSpace($ui[$field].Text) -or -not [IO.Path]::IsPathRooted($ui[$field].Text)) { throw 'Enter full paths for the data and cache folders.' }
  $ui[$field].Text=[IO.Path]::GetFullPath($ui[$field].Text)
  if ((Test-Path -LiteralPath $ui[$field].Text) -and -not (Test-Path -LiteralPath $ui[$field].Text -PathType Container)) { throw 'Data and cache paths must point to folders.' }
 }
 $d=$ui.Data.Text.TrimEnd('\'); $c=$ui.Cache.Text.TrimEnd('\')
 if ($d -eq $c -or $d.StartsWith($c+'\',[StringComparison]::OrdinalIgnoreCase) -or $c.StartsWith($d+'\',[StringComparison]::OrdinalIgnoreCase)) { throw 'Choose separate data and cache folders. Neither folder can be inside the other.' }
 if (Test-Path -LiteralPath (Join-Path $d 'ttdb')) { throw 'This folder contains game assets. Select the Vodka user data folder.' }
 if ($ui.FG.SelectedIndex -lt 0 -or $null -eq $ui.Cap.SelectedItem -or $null -eq $ui.Console.SelectedItem) { throw 'Select all graphics settings.' }
 $settings=[ordered]@{game=$ui.Game.Text;data=$d;cache=$c;fg=$ui.FG.SelectedIndex;cap=$ui.Cap.SelectedItem;console=$ui.Console.SelectedItem;adaptive=[bool]$ui.Adaptive.IsChecked;selective=[bool]$ui.Selective.IsChecked;showFps=[bool]$ui.ShowFps.IsChecked}
 $settings | ConvertTo-Json | Set-Content -LiteralPath $configPath -Encoding UTF8
}
function Select-Folder($target) {
 $dialog=New-Object Windows.Forms.FolderBrowserDialog
 $dialog.Description='Select an existing folder or create a dedicated one'
 $dialog.SelectedPath=$target.Text
 if ($dialog.ShowDialog() -eq 'OK') { $target.Text=$dialog.SelectedPath }
 $dialog.Dispose()
}
$ui.BrowseGame.Add_Click({ $dlg=New-Object Windows.Forms.OpenFileDialog; $dlg.Filter='Executable (*.exe)|*.exe'; if ($dlg.ShowDialog() -eq 'OK') {$ui.Game.Text=$dlg.FileName}; $dlg.Dispose() })
$ui.BrowseData.Add_Click({ Select-Folder $ui.Data })
$ui.BrowseCache.Add_Click({ Select-Folder $ui.Cache })
$ui.Save.Add_Click({ try {Save-Settings; $ui.Status.Text='Settings saved.'} catch {$ui.Status.Text=$_.Exception.Message} })
$ui.Logs.Add_Click({ Start-Process explorer.exe -ArgumentList ('"'+(Join-Path $root 'logs')+'"') })
$script:worker=$null
$ui.Launch.Add_Click({
 try {
  if (Get-Process vodka -ErrorAction SilentlyContinue) { throw 'The game is already running. Close it before launching another profile.' }
  if ($ui.ShowFps.IsChecked -and !(Test-Path -LiteralPath (Join-Path $root 'telemetry\PresentMon.exe') -PathType Leaf)) { throw 'Install PresentMon in the telemetry folder or turn off the FPS counter.' }
  Save-Settings
  $fg=@('off','2x','3x','4x')[$ui.FG.SelectedIndex]
  # Encode a script containing single-quoted literals, not interpolated shell arguments.
  $q={param($value) "'"+([string]$value).Replace("'","''")+"'"}
  $command="& $(& $q (Join-Path $root 'Start-1440p.ps1')) -GameExe $(& $q $ui.Game.Text) -DataDirectory $(& $q $ui.Data.Text) -CacheDirectory $(& $q $ui.Cache.Text) -FrameGeneration $fg -FrameCap $($ui.Cap.SelectedItem) -ConsoleProfile $($ui.Console.SelectedItem)"
  if (-not $ui.Selective.IsChecked) {$command+=' -PipelineMode full'}
  if (-not $ui.Adaptive.IsChecked) {$command+=' -Baseline'}
  if ($ui.ShowFps.IsChecked) {$command+=' -ShowFps'}
  $encoded=[Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
  $script:worker=Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-EncodedCommand',$encoded) -WindowStyle Hidden -PassThru -RedirectStandardError (Join-Path $root 'launcher-error.log')
  $ui.Launch.IsEnabled=$false; $ui.Status.Text='Launching. The first load may take a while.'
 } catch {$ui.Status.Text=$_.Exception.Message}
})
$timer=New-Object Windows.Threading.DispatcherTimer
$timer.Interval=[TimeSpan]::FromSeconds(2)
$timer.Add_Tick({
 if ($script:worker) {
  if ($script:worker.HasExited) {
   $ui.Launch.IsEnabled=$true
   $err=Get-Content -LiteralPath (Join-Path $root 'launcher-error.log') -Raw -ErrorAction SilentlyContinue
   $ui.Status.Text=if ($err) {'Launch failed: '+$err} else {'Session ended. Your report is in the logs folder.'}
   $script:worker=$null
  } elseif (Get-Process vodka -ErrorAction SilentlyContinue) {$ui.Status.Text='Game running · Recording performance'}
 }
})
if ($CheckOnly) { $window.Close(); 'Launcher loaded successfully'; return }
$timer.Start()
try {[void]$window.ShowDialog()} finally {$timer.Stop()}
