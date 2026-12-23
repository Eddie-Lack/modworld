# Plays a pack alone in the Windows game's window for a number of frames, then quits. It writes the game's log, and
# pictures of the window at the frames asked for. Keep the pictures out of the repository.
#   run.ps1 -Game DIR -Pack DIR -Frames N [-Shots "100,200"] [-Out DIR] [-Level 10] [-In "FROM-TO:BUTTONS:X:Y;..."]
# -Game is the folder with g64coopdx.exe. The ROM is the file that GLOVER_ROM names. -Out must be a folder beside
# the game's folder: the game splits G64_TEST_SHOTS at its first colon, so the pictures' path has no drive letter.
param([string]$Game, [string]$Pack, [int]$Frames = 600, [string]$Shots = "", [string]$Out = "out",
      [int]$Level = 10, [string]$In = "", [int]$Port = 27411, [int]$Timeout = 300)
$rom = $env:GLOVER_ROM
New-Item -ItemType Directory -Force $Out | Out-Null
Remove-Item "$Out\game.log", "$Out\stdout.txt", "$Out\stderr.txt" -ErrorAction SilentlyContinue
$env:WEEMITT_QUIT_FRAMES = "$($Frames * 3 + 300)"
if ($Shots) { $env:G64_TEST_SHOTS = "..\" + (Split-Path $Out -Leaf) + "\shot:$Shots" } else { Remove-Item Env:G64_TEST_SHOTS -ErrorAction SilentlyContinue }
if ($In) { $env:G64_TEST_INPUT = $In } else { Remove-Item Env:G64_TEST_INPUT -ErrorAction SilentlyContinue }
$env:SDL_AUDIODRIVER = "dummy"
$a = @("--rom", "`"$rom`"", "--host", "$Port", "--start-alone", "--pack", "`"$Pack`"", "--start-level", "$Level", "--skip-intro",
       "--log", "`"$Out\game.log`"")
# A minimized window draws nothing: the window shows when pictures are asked for.
$p = Start-Process -FilePath "$Game\g64coopdx.exe" -ArgumentList $a -PassThru -WindowStyle $(if ($Shots) { "Normal" } else { "Minimized" }) `
     -WorkingDirectory $Game -RedirectStandardOutput "$Out\stdout.txt" -RedirectStandardError "$Out\stderr.txt"
if (-not $p.WaitForExit($Timeout * 1000)) { Stop-Process -Id $p.Id -Force; "TIMEOUT: stopped the game" }
"exit code: $($p.ExitCode)"
