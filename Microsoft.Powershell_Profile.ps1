# Network Utilities
function Get-PubIP {
    try {
        (Invoke-WebRequest http://ifconfig.me/ip -UseBasicParsing).Content
    } catch {
        Write-Error "Unable to retrieve public IP."
    }
}

# Open WinUtil full-release
function winutil { irm https://christitus.com/win | iex }

# Open WinUtil dev-release
function winutildev {
    if (Get-Command -Name "WinUtilDev_Override" -ErrorAction SilentlyContinue) {
        WinUtilDev_Override
    } else {
        irm https://christitus.com/windev | iex
    }
}

# System Utilities
function admin {
    param([string[]]$args)
    if ($args.Count -gt 0) {
        $argList = $args -join ' '
        Start-Process wt -Verb runAs -ArgumentList "pwsh.exe -NoExit -Command $argList"
    } else {
        Start-Process wt -Verb runAs
    }
}
Set-Alias -Name su -Value admin

function uptime {
    try {
        $dateFormat = [System.Globalization.CultureInfo]::CurrentCulture.DateTimeFormat.ShortDatePattern
        $timeFormat = [System.Globalization.CultureInfo]::CurrentCulture.DateTimeFormat.LongTimePattern

        if ($PSVersionTable.PSVersion.Major -eq 5) {
            $lastBoot = (Get-WmiObject win32_operatingsystem).LastBootUpTime
            $bootTime = [System.Management.ManagementDateTimeConverter]::ToDateTime($lastBoot)
            $lastBoot = $bootTime.ToString("$dateFormat $timeFormat")
        } else {
            $lastBoot = (Get-Uptime -Since).ToString("$dateFormat $timeFormat")
            $bootTime = [System.DateTime]::ParseExact($lastBoot, "$dateFormat $timeFormat", [System.Globalization.CultureInfo]::InvariantCulture)
        }

        $formattedBootTime = $bootTime.ToString("dddd, MMMM dd, yyyy HH:mm:ss", [System.Globalization.CultureInfo]::InvariantCulture) + " [$lastBoot]"
        Write-Host "System started on: $formattedBootTime" -ForegroundColor DarkGray

        $uptime = (Get-Date) - $bootTime
        Write-Host ("Uptime: {0} days, {1} hours, {2} minutes, {3} seconds" -f $uptime.Days, $uptime.Hours, $uptime.Minutes, $uptime.Seconds) -ForegroundColor Blue
    } catch {
        Write-Error "An error occurred while retrieving system uptime."
    }
}

function reload-profile { & $profile }

function unzip ($file) {
    Write-Output "Extracting $file to $pwd"
    $fullFile = Get-ChildItem -Path $pwd -Filter $file | ForEach-Object { $_.FullName }
    Expand-Archive -Path $fullFile -DestinationPath $pwd
}

function hb {
    if ($args.Length -eq 0) { Write-Error "No file path specified."; return }
    $FilePath = $args[0]
    if (Test-Path $FilePath) {
        $Content = Get-Content $FilePath -Raw
    } else { Write-Error "File path does not exist."; return }
    $uri = "http://bin.christitus.com/documents"
    try {
        $response = Invoke-RestMethod -Uri $uri -Method Post -Body $Content -ErrorAction Stop
        $url = "http://bin.christitus.com/$($response.key)"
        Set-Clipboard $url
        Write-Output "$url copied to clipboard."
    } catch { Write-Error "Failed to upload the document. Error: $_" }
}

function grep($regex, $dir) {
    if ($dir) { Get-ChildItem $dir | Select-String $regex }
    else { $input | Select-String $regex }
}

function df { Get-Volume }

function sed($file, $find, $replace) {
    (Get-Content $file).Replace($find, $replace) | Set-Content $file
}

function which($name) { Get-Command $name | Select-Object -ExpandProperty Definition }

function export($name, $value) { Set-Item -Force -Path "env:$name" -Value $value }

function pkill($name) { Get-Process $name -ErrorAction SilentlyContinue | Stop-Process }

function pgrep($name) { Get-Process $name }

function head { param($Path, $n = 10) Get-Content $Path -Head $n }

function nf { param($name) New-Item -ItemType "file" -Path . -Name $name }

function mkcd { param($dir) mkdir $dir -Force; Set-Location $dir }

function trash($path) {
    $fullPath = (Resolve-Path -Path $path).Path
    if (Test-Path $fullPath) {
        $item = Get-Item $fullPath
        $parentPath = if ($item.PSIsContainer) { $item.Parent.FullName } else { $item.DirectoryName }
        $shell = New-Object -ComObject 'Shell.Application'
        $shellItem = $shell.NameSpace($parentPath).ParseName($item.Name)
        if ($item) {
            $shellItem.InvokeVerb('delete')
            Write-Host "Item '$fullPath' has been moved to the Recycle Bin."
        } else { Write-Host "Error: Could not find the item '$fullPath' to trash." }
    } else { Write-Host "Error: Item '$fullPath' does not exist." }
}

# Quality of Life Aliases
function docs { Set-Location -Path ([Environment]::GetFolderPath("MyDocuments")) }
function dtop { Set-Location -Path ([Environment]::GetFolderPath("Desktop")) }

function k9 { Stop-Process -Name $args[0] }
function la { Get-ChildItem | Format-Table -AutoSize }
function ll { Get-ChildItem -Force | Format-Table -AutoSize }

# Git Shortcuts
function gs { git status }
function ga { git add . }
function gc { param($m) git commit -m "$m" }
function gpush { git push }
function gpull { git pull }
function g { __zoxide_z github }
function gcl { git clone "$args" }
function gcom { git add .; git commit -m "$args" }
function lazyg { git add .; git commit -m "$args"; git push }

function sysinfo { Get-ComputerInfo }

function flushdns { Clear-DnsClientCache; Write-Host "DNS has been flushed" }

function cpy { Set-Clipboard $args[0] }
function pst { Get-Clipboard }

# PSReadLine Configuration
$PSReadLineOptions = @{
    EditMode = 'Windows'
    HistoryNoDuplicates = $true
    HistorySearchCursorMovesToEnd = $true
    Colors = @{
        Command = '#87CEEB'; Parameter = '#98FB98'; Operator = '#FFB6C1'
        Variable = '#DDA0DD'; String = '#FFDAB9'; Number = '#B0E0E6'
        Type = '#F0E68C'; Comment = '#D3D3D3'; Keyword = '#8367c7'; Error = '#FF6347'
    }
    PredictionSource = 'History'
    PredictionViewStyle = 'ListView'
    BellStyle = 'None'
}
Set-PSReadLineOption @PSReadLineOptions

Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Chord 'Ctrl+d' -Function DeleteChar
Set-PSReadLineKeyHandler -Chord 'Ctrl+w' -Function BackwardDeleteWord
Set-PSReadLineKeyHandler -Chord 'Alt+d' -Function DeleteWord
Set-PSReadLineKeyHandler -Chord 'Ctrl+LeftArrow' -Function BackwardWord
Set-PSReadLineKeyHandler -Chord 'Ctrl+RightArrow' -Function ForwardWord
Set-PSReadLineKeyHandler -Chord 'Ctrl+z' -Function Undo
Set-PSReadLineKeyHandler -Chord 'Ctrl+y' -Function Redo

Set-PSReadLineOption -AddToHistoryHandler {
    param($line)
    $sensitive = @('password','secret','token','apikey','connectionstring')
    $hasSensitive = $sensitive | Where-Object { $line -match $_ }
    return ($null -eq $hasSensitive)
}

function Set-PredictionSource {
    if (Get-Command -Name "Set-PredictionSource_Override" -ErrorAction SilentlyContinue) {
        Set-PredictionSource_Override
    } else {
        Set-PSReadLineOption -PredictionSource HistoryAndPlugin
        Set-PSReadLineOption -MaximumHistoryCount 10000
    }
}
Set-PredictionSource

# Custom completion for common commands
$scriptblock = {
    param($wordToComplete, $commandAst, $cursorPosition)
    $customCompletions = @{
        'git' = @('status', 'add', 'commit', 'push', 'pull', 'clone', 'checkout')
        'npm' = @('install', 'start', 'run', 'test', 'build')
        'deno' = @('run', 'compile', 'bundle', 'test', 'lint', 'fmt', 'cache', 'info', 'doc', 'upgrade')
    }
    
    $command = $commandAst.CommandElements[0].Value
    if ($customCompletions.ContainsKey($command)) {
        $customCompletions[$command] | Where-Object { $_ -like "$wordToComplete*" } | ForEach-Object {
            [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
        }
    }
}
Register-ArgumentCompleter -Native -CommandName git, npm, deno -ScriptBlock $scriptblock

$scriptblock = {
    param($wordToComplete, $commandAst, $cursorPosition)
    dotnet complete --position $cursorPosition $commandAst.ToString() |
        ForEach-Object {
            [System.Management.Automation.CompletionResult]::new($_, $_, 'ParameterValue', $_)
        }
}
Register-ArgumentCompleter -Native -CommandName dotnet -ScriptBlock $scriptblock

if (Get-Command -Name "Get-Theme_Override" -ErrorAction SilentlyContinue){
    Get-Theme_Override;
} else {
    oh-my-posh init pwsh --config https://raw.githubusercontent.com/JanDeDobbeleer/oh-my-posh/main/themes/cobalt2.omp.json | Invoke-Expression
}

if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    Invoke-Expression (& { (zoxide init --cmd z powershell | Out-String) })
} else {
    Write-Host "zoxide command not found. Attempting to install via winget..."
    try {
        winget install -e --id ajeetdsouza.zoxide
        Write-Host "zoxide installed successfully. Initializing..."
        Invoke-Expression (& { (zoxide init --cmd z powershell | Out-String) })
    } catch {
        Write-Error "Failed to install zoxide. Error: $_"
    }
}

# Help Function
function Show-Help {
    $helpText = @"
$($PSStyle.Foreground.Cyan)PowerShell Profile Help$($PSStyle.Reset)
$($PSStyle.Foreground.Yellow)=======================$($PSStyle.Reset)
$($PSStyle.Foreground.Green)Update-Profile$($PSStyle.Reset) - Checks for profile updates from a remote repository and updates if necessary.
$($PSStyle.Foreground.Green)Update-PowerShell$($PSStyle.Reset) - Checks for the latest PowerShell release and updates if a new version is available.
$($PSStyle.Foreground.Green)Edit-Profile$($PSStyle.Reset) - Opens the current user's profile for editing using the configured editor.

$($PSStyle.Foreground.Cyan)Git Shortcuts$($PSStyle.Reset)
$($PSStyle.Foreground.Yellow)=======================$($PSStyle.Reset)
$($PSStyle.Foreground.Green)g$($PSStyle.Reset) - Changes to the GitHub directory.
$($PSStyle.Foreground.Green)ga$($PSStyle.Reset) - Shortcut for 'git add .'.
$($PSStyle.Foreground.Green)gc$($PSStyle.Reset) <message> - Shortcut for 'git commit -m'.
$($PSStyle.Foreground.Green)gcom$($PSStyle.Reset) <message> - Adds all changes and commits with the specified message.
$($PSStyle.Foreground.Green)gp$($PSStyle.Reset) - Shortcut for 'git push'.
$($PSStyle.Foreground.Green)gs$($PSStyle.Reset) - Shortcut for 'git status'.
$($PSStyle.Foreground.Green)lazyg$($PSStyle.Reset) <message> - Adds all changes, commits with the specified message, and pushes to the remote repository.

$($PSStyle.Foreground.Cyan)Shortcuts$($PSStyle.Reset)
$($PSStyle.Foreground.Yellow)=======================$($PSStyle.Reset)
$($PSStyle.Foreground.Green)cpy$($PSStyle.Reset) <text> - Copies the specified text to the clipboard.
$($PSStyle.Foreground.Green)df$($PSStyle.Reset) - Displays information about volumes.
$($PSStyle.Foreground.Green)docs$($PSStyle.Reset) - Changes the current directory to the user's Documents folder.
$($PSStyle.Foreground.Green)dtop$($PSStyle.Reset) - Changes the current directory to the user's Desktop folder.
$($PSStyle.Foreground.Green)ep$($PSStyle.Reset) - Opens the profile for editing.
$($PSStyle.Foreground.Green)export$($PSStyle.Reset) <name> <value> - Sets an environment variable.
$($PSStyle.Foreground.Green)ff$($PSStyle.Reset) <name> - Finds files recursively with the specified name.
$($PSStyle.Foreground.Green)flushdns$($PSStyle.Reset) - Clears the DNS cache.
$($PSStyle.Foreground.Green)Get-PubIP$($PSStyle.Reset) - Retrieves the public IP address of the machine.
$($PSStyle.Foreground.Green)grep$($PSStyle.Reset) <regex> [dir] - Searches for a regex pattern in files within the specified directory or from the pipeline input.
$($PSStyle.Foreground.Green)hb$($PSStyle.Reset) <file> - Uploads the specified file's content to a hastebin-like service and returns the URL.
$($PSStyle.Foreground.Green)head$($PSStyle.Reset) <path> [n] - Displays the first n lines of a file (default 10).
$($PSStyle.Foreground.Green)k9$($PSStyle.Reset) <name> - Kills a process by name.
$($PSStyle.Foreground.Green)la$($PSStyle.Reset) - Lists all files in the current directory with detailed formatting.
$($PSStyle.Foreground.Green)ll$($PSStyle.Reset) - Lists all files, including hidden, in the current directory with detailed formatting.
$($PSStyle.Foreground.Green)mkcd$($PSStyle.Reset) <dir> - Creates and changes to a new directory.
$($PSStyle.Foreground.Green)nf$($PSStyle.Reset) <name> - Creates a new file with the specified name.
$($PSStyle.Foreground.Green)pgrep$($PSStyle.Reset) <name> - Lists processes by name.
$($PSStyle.Foreground.Green)pkill$($PSStyle.Reset) <name> - Kills processes by name.
$($PSStyle.Foreground.Green)gs$($PSStyle.Reset) - Shortcut for 'git status'.
$($PSStyle.Foreground.Green)ga$($PSStyle.Reset) - Shortcut for 'git add .'.
$($PSStyle.Foreground.Green)gc$($PSStyle.Reset) <message> - Shortcut for 'git commit -m'.
$($PSStyle.Foreground.Green)gpush$($PSStyle.Reset) - Shortcut for 'git push'.
$($PSStyle.Foreground.Green)gpull$($PSStyle.Reset) - Shortcut for 'git pull'.
$($PSStyle.Foreground.Green)g$($PSStyle.Reset) - Changes to the GitHub directory.
$($PSStyle.Foreground.Green)gcom$($PSStyle.Reset) <message> - Adds all changes and commits with the specified message.
$($PSStyle.Foreground.Green)lazyg$($PSStyle.Reset) <message> - Adds all changes, commits with the specified message, and pushes to the remote repository.
$($PSStyle.Foreground.Green)sysinfo$($PSStyle.Reset) - Displays detailed system information.
$($PSStyle.Foreground.Green)flushdns$($PSStyle.Reset) - Clears the DNS cache.
$($PSStyle.Foreground.Green)cpy$($PSStyle.Reset) <text> - Copies the specified text to the clipboard.
$($PSStyle.Foreground.Green)pst$($PSStyle.Reset) - Retrieves text from the clipboard.
$($PSStyle.Foreground.Green)reload-profile$($PSStyle.Reset) - Reloads the current user's PowerShell profile.
$($PSStyle.Foreground.Green)sed$($PSStyle.Reset) <file> <find> <replace> - Replaces text in a file.
$($PSStyle.Foreground.Green)sysinfo$($PSStyle.Reset) - Displays detailed system information.
$($PSStyle.Foreground.Green)tail$($PSStyle.Reset) <path> [n] - Displays the last n lines of a file (default 10).
$($PSStyle.Foreground.Green)touch$($PSStyle.Reset) <file> - Creates a new empty file.
$($PSStyle.Foreground.Green)unzip$($PSStyle.Reset) <file> - Extracts a zip file to the current directory.
$($PSStyle.Foreground.Green)uptime$($PSStyle.Reset) - Displays the system uptime.
$($PSStyle.Foreground.Green)which$($PSStyle.Reset) <name> - Shows the path of the command.
$($PSStyle.Foreground.Green)winutil$($PSStyle.Reset) - Runs the latest WinUtil full-release script from Chris Titus Tech.
$($PSStyle.Foreground.Green)winutildev$($PSStyle.Reset) - Runs the latest WinUtil pre-release script from Chris Titus Tech.
$($PSStyle.Foreground.Yellow)=======================$($PSStyle.Reset)

Use '$($PSStyle.Foreground.Magenta)Show-Help$($PSStyle.Reset)' to display this help message.
"@
    Write-Host $helpText
}

if (Test-Path "$PSScriptRoot\CTTcustom.ps1") {
    Invoke-Expression -Command "& `"$PSScriptRoot\CTTcustom.ps1`""
}

Write-Host "$($PSStyle.Foreground.Yellow)Use 'Show-Help' to display help$($PSStyle.Reset)"

function refreshenv {
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
}
function go { param($path) Set-Location -Path $path }
function restartps { powershell -NoExit }
function killapp { param($name) Stop-Process -Name $name -Force }
function myip { Invoke-RestMethod -Uri "http://ifconfig.me" }
function sysinfo { Get-ComputerInfo | Format-Table -AutoSize }
Set-Alias ll Get-ChildItem
function unzip { param($zip, $dest) Expand-Archive -Path $zip -DestinationPath $dest }
function jsonpretty { param($jsonPath) Get-Content $jsonPath | ConvertFrom-Json | ConvertTo-Json -Depth 10 }
function getip { Invoke-RestMethod -Uri "https://api64.ipify.org?format=json" }
function lastdl { Invoke-Item (Get-ChildItem $env:USERPROFILE\Downloads | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName }
function backup { param($file) Copy-Item $file "$file.bak" }
function fastshutdown { Stop-Computer -Force }
function fastrestart { Restart-Computer -Force }
function gpush { git add .; git commit -m "Auto commit"; git push }
function gpull { git pull }
function updateapps { winget upgrade --all }
function batchrename { param($folder, $pattern) Get-ChildItem $folder | Rename-Item -NewName { $_.Name -replace $pattern } }
function note { param($text) Add-Content -Path "$env:USERPROFILE\Documents\notes.txt" -Value $text }
Set-Alias getnote Get-Content
function zip { param($src, $dest) Compress-Archive -Path $src -DestinationPath $dest }
function shutdownin { param($minutes) Start-Sleep -Seconds ($minutes * 60); Stop-Computer -Force }
function watchfolder { param($folder) Register-ObjectEvent -InputObject (Get-Item $folder) -EventName "Changed" -Action { Write-Host "Folder changed: $folder" -ForegroundColor Green } }
function history { Get-History | Sort-Object -Property ExecutionCount -Descending }
function csvtojson { param($csvPath) Import-Csv $csvPath | ConvertTo-Json -Depth 5 }
function wins {
    winget install @args
}
function wlist {
    winget list @args
}
function wls {
    winget search @args
}
function vive   { vivetool /enable /id:$args }
function vived  { vivetool /disable /id:$args }
function viver  { vivetool /reset /id:$args }
function viveq  { vivetool /query | grep $args }   # bonus: quick search






function bo3 {
    $exe = 'E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III\t7x.exe'
    if (Test-Path -Path $exe) {
        Start-Process -FilePath $exe
    } else { Write-Error "Executable not found: $exe" }
}

function blackops3 {
    $folder = 'E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III'
    if (Test-Path -Path $folder) {
        Set-Location -Path $folder
        Start-Process explorer -ArgumentList $folder
    } else { Write-Error "Folder not found: $folder" }
}

# --- Call of Duty launch helpers and shortcuts added by script
function Start-GameExe {
    param([string]$Folder, [string[]]$Preferred)
    if (-not (Test-Path $Folder)) {
        Write-Error "Folder not found: $Folder"
        return
    }
    foreach ($p in $Preferred) {
        $f = Get-ChildItem -Path $Folder -Filter $p -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($f) { Start-Process -FilePath $f.FullName; return }
    }
    $exclude = @('dxsetup.exe','vcredist','unins','pbsetup.exe','pbsvc.exe','ReShade_Setup.exe','steamcmd.exe','steamerrorreporter.exe','7za.exe')
    $all = Get-ChildItem -Path $Folder -Filter *.exe -Recurse -ErrorAction SilentlyContinue | Where-Object {
        $n = $_.Name.ToLower(); -not ($exclude | ForEach-Object { $n -like "*$_*" })
    } | Select-Object -First 1
    if ($all) { Start-Process -FilePath $all.FullName } else { Write-Error "No suitable exe found in $Folder" }
}

function Start-Game {
    param([string[]]$Folders, [string[]]$Preferred)
    $folder = $Folders | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $folder) { Write-Error "None of these folders exist: $($Folders -join ', ')"; return }
    Start-GameExe -Folder $folder -Preferred $Preferred
}

function bo3 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III') -Preferred @('t7x.exe','BlackOps3.exe','BlackOps3ServerInstaller\\UnrankedServer\\boiii.exe') }
function blackops3 { $folder='E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III'; if(Test-Path $folder){ Set-Location -Path $folder; Start-Process explorer -ArgumentList $folder } else { Write-Error "Folder not found: $folder" } }
function bo4 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 4') -Preferred @('Launch Project BO4.exe','BlackOps4.exe') }
function bo2 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 2','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 2') -Preferred @('plutonium.exe','BlackOps2.exe') }
function bo1 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops') -Preferred @('plutonium.exe','BlackOps.exe') }
function waw { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - World At War','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - World At War') -Preferred @('plutonium.exe','CoDWaW.exe') }
function mw3 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 3 (2011)','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 3 (2011)') -Preferred @('plutonium.exe','iw5mp.exe') }
function mw2 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2','E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2\\Call of Duty Modern Warfare 2','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2') -Preferred @('iw4mp.exe') }
function cod4 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty 4 - Modern Warfare','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty 4 - Modern Warfare') -Preferred @('iw3mp.exe') }
function coddeluxe { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Deluxe Edition\\Call of Duty Deluxe Edition') -Preferred @('CoDMP.exe','CoDSP.exe') }
# --- end additions

# --- Call of Duty launch helpers and shortcuts added by script
function Start-GameExe {
    param([string]$Folder, [string[]]$Preferred)
    if (-not (Test-Path $Folder)) {
        Write-Error "Folder not found: $Folder"
        return
    }
    foreach ($p in $Preferred) {
        $f = Get-ChildItem -Path $Folder -Filter $p -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($f) { Start-Process -FilePath $f.FullName; return }
    }
    $exclude = @('dxsetup.exe','vcredist','unins','pbsetup.exe','pbsvc.exe','ReShade_Setup.exe','steamcmd.exe','steamerrorreporter.exe','7za.exe')
    $all = Get-ChildItem -Path $Folder -Filter *.exe -Recurse -ErrorAction SilentlyContinue | Where-Object {
        $n = $_.Name.ToLower(); -not ($exclude | ForEach-Object { $n -like "*$_*" })
    } | Select-Object -First 1
    if ($all) { Start-Process -FilePath $all.FullName } else { Write-Error "No suitable exe found in $Folder" }
}

function Start-Game {
    param([string[]]$Folders, [string[]]$Preferred)
    $folder = $Folders | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $folder) { Write-Error "None of these folders exist: $($Folders -join ', ')"; return }
    Start-GameExe -Folder $folder -Preferred $Preferred
}

function bo3 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III') -Preferred @('t7x.exe','BlackOps3.exe','BlackOps3ServerInstaller\\UnrankedServer\\boiii.exe') }
function blackops3 { $folder='E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III'; if(Test-Path $folder){ Set-Location -Path $folder; Start-Process explorer -ArgumentList $folder } else { Write-Error "Folder not found: $folder" } }
function bo4 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 4') -Preferred @('Launch Project BO4.exe','BlackOps4.exe') }
function bo2 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 2','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 2') -Preferred @('plutonium.exe','BlackOps2.exe') }
function bo1 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops') -Preferred @('plutonium.exe','BlackOps.exe') }
function waw { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - World At War','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - World At War') -Preferred @('plutonium.exe','CoDWaW.exe') }
function mw3 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 3 (2011)','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 3 (2011)') -Preferred @('plutonium.exe','iw5mp.exe') }
function mw2 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2','E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2\\Call of Duty Modern Warfare 2','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2') -Preferred @('iw4mp.exe') }
function cod4 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty 4 - Modern Warfare','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty 4 - Modern Warfare') -Preferred @('iw3mp.exe') }
function coddeluxe { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Deluxe Edition\\Call of Duty Deluxe Edition') -Preferred @('CoDMP.exe','CoDSP.exe') }
# --- end additions

# --- Call of Duty launch helpers and shortcuts added by script
function Start-GameExe {
    param([string]$Folder, [string[]]$Preferred)
    if (-not (Test-Path $Folder)) {
        Write-Error "Folder not found: $Folder"
        return
    }
    foreach ($p in $Preferred) {
        $f = Get-ChildItem -Path $Folder -Filter $p -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($f) { Start-Process -FilePath $f.FullName; return }
    }
    $exclude = @('dxsetup.exe','vcredist','unins','pbsetup.exe','pbsvc.exe','ReShade_Setup.exe','steamcmd.exe','steamerrorreporter.exe','7za.exe')
    $all = Get-ChildItem -Path $Folder -Filter *.exe -Recurse -ErrorAction SilentlyContinue | Where-Object {
        $n = $_.Name.ToLower(); -not ($exclude | ForEach-Object { $n -like "*$_*" })
    } | Select-Object -First 1
    if ($all) { Start-Process -FilePath $all.FullName } else { Write-Error "No suitable exe found in $Folder" }
}

function Start-Game {
    param([string[]]$Folders, [string[]]$Preferred)
    $folder = $Folders | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $folder) { Write-Error "None of these folders exist: $($Folders -join ', ')"; return }
    Start-GameExe -Folder $folder -Preferred $Preferred
}

# Array variable creator
function New-Array { 
    param([string]$VarName, [string[]]$Items)
    $arrayString = $Items -join '","'
    Invoke-Expression "`$$VarName = @(`"$arrayString`")"
}
Set-Alias +var New-Array

# Alias name: rusb  (reboot to USB)
function rusb {
    $UsbBoot = Get-BitLockerVolume -MountPoint C: -ErrorAction SilentlyContinue | 
               Where-Object { $_.ProtectionStatus -eq 'On' } 
    if ($UsbBoot) { 
        Write-Warning "BitLocker is enabled – suspend it first or unlock the drive!"
        return 
    }
    
    shutdown /r /fw /t 0
}
Set-Alias -Name rusb -Value Reboot-ToUSB

# MISC / TESTING / FUN ALIAS SET.
function bo3 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III') -Preferred @('t7x.exe','BlackOps3.exe','BlackOps3ServerInstaller\\UnrankedServer\\boiii.exe') }
function blackops3 { $folder='E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops III'; if(Test-Path $folder){ Set-Location -Path $folder; Start-Process explorer -ArgumentList $folder } else { Write-Error "Folder not found: $folder" } }
function bo4 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 4') -Preferred @('Launch Project BO4.exe','BlackOps4.exe') }
function bo2 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 2','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops 2') -Preferred @('BlackOps2.exe') }
function bo1 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Black Ops') -Preferred @('BlackOps.exe') }
function waw { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - World At War','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - World At War') -Preferred @('CoDWaW.exe') }
function mw3 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 3 (2011)','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 3 (2011)') -Preferred @('iw5mp.exe') }
function mw2 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2','E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2\\Call of Duty Modern Warfare 2','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Modern Warfare 2') -Preferred @('iw4mp.exe') }
function cod4 { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty 4 - Modern Warfare','F:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty 4 - Modern Warfare') -Preferred @('iw3mp.exe') }
function coddeluxe { Start-Game -Folders @('E:\Games\HydraGamesLauncher\CallofDutyCollection\DownloadedGames\Call of Duty - Deluxe Edition\\Call of Duty Deluxe Edition') -Preferred @('CoDMP.exe','CoDSP.exe') }



