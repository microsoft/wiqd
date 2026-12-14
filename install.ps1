# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

#   ██╗    ██╗██╗ ██████╗ ██████╗
#   ██║    ██║██║██╔═══██╗██╔══██╗
#   ██║ █╗ ██║██║██║   ██║██║  ██║
#   ██║███╗██║██║██║▄▄ ██║██║  ██║
#   ╚███╔███╔╝██║╚██████╔╝██████╔╝
#    ╚══╝╚══╝ ╚═╝ ╚══▀▀═╝ ╚═════╝
#
# wiqd Installer
# Usage: iex "& { $(irm 'https://aka.ms/wiqd/install.ps1') }"
#
# Or for safer review-before-run:
#   irm "https://aka.ms/wiqd/install.ps1" -OutFile install.ps1
#   Get-Content install.ps1   # review
#   .\install.ps1             # run
#
# Installs the wiqd CLI and retained integrations:
#   1. Verify caller-provided Node.js/npm at the supported floor
#   2. @microsoft/wiqd (npm global package — includes extension payloads)
#   3. Verify installation (`wiqd doctor` reconciles active managed Work IQ
#      and Eval generations; related commands retry if verification was incomplete)
#   4. Work IQ VS Code extension (optional)
#   5. Host-plugin installation for supported hosts already on PATH.
#      Skip with -SkipPlugin.
#
# Acquisition is npm registry by default. -Tarball may supply one explicit
# compatible host package. Source/Repo/Local/NodeManager/
# NodeVersion inputs are retired and fail with migration guidance.
#
# -Force         Full reinstall, end-to-end. Bypasses every "already installed"
#                short-circuit:
#                  * Step 2 (wiqd CLI): reinstall even when the version matches.
#                                       Doctor separately reconciles
#                                       extension-managed Eval/Work IQ.
#                  * Step 4 (VS Code extension): re-run --install-extension --force
#                                                even if the extension is already
#                                                listed by `code --list-extensions`.
#
# Requires: Internet access.

# CmdletBinding makes PowerShell reject unknown/misspelled parameters (e.g. a
# typo'd -FirstParth) with a clear error instead of silently swallowing them
# into $args and running a partial install. This mirrors the bash installer,
# whose arg parser already exits on an unknown option.
[CmdletBinding()]
param(
    # Retired inputs remain parseable only to provide migration diagnostics.
    [string]$Source,
    # Keep default installs on the compatible release while newer packages clear quarantine.
    [string]$Version = "1.3.0",
    [ValidateSet("latest", "preview", "dev", "alpha")]
    [string]$Channel,
    [string]$Repo,
    [switch]$SkipVSCode,
    [switch]$SkipPlugin,
    [switch]$PluginNonFatal,
    [switch]$Insiders,
    [string]$NodeVersion,
    [switch]$Force,
    [switch]$Local,
    [string]$Tarball,
    [string]$NodeManager
)

# Windows PowerShell 5.1 lacks features wiqd's installer relies on (the
# $PSNativeCommandUseErrorActionPreference native-error gate below, ternary
# and null-coalescing operators, && chaining), so it fails cryptically partway
# through. Refuse up front with an actionable message. Placed immediately after
# param() (PowerShell's required-first block) so the gate runs before any other
# logic. Under pwsh 7+ — including CI and the dot-sourced test harness — the
# condition is false and this is a no-op.
if ($PSVersionTable.PSVersion.Major -lt 7) {
    Write-Host "`n  X Windows PowerShell $($PSVersionTable.PSVersion) is not supported." -ForegroundColor Red
    Write-Host "    wiqd requires PowerShell 7 or later.`n" -ForegroundColor Red
    Write-Host "    Install PowerShell 7:" -ForegroundColor Yellow
    Write-Host "      winget install Microsoft.PowerShell`n" -ForegroundColor Yellow
    Write-Host "    Then re-run this installer from pwsh (not powershell.exe):" -ForegroundColor Yellow
    Write-Host "      pwsh -Command `"iex `"`"& { `$(irm 'https://aka.ms/wiqd/install.ps1') }`"`"`"`n" -ForegroundColor Yellow
    # Also emit to stderr: when `wiqd update` runs this script under an EOL pwsh 6,
    # it captures stderr (not the Write-Host host stream) to build its failure
    # message — without this line the user gets a generic "update failed".
    [Console]::Error.WriteLine("Windows PowerShell $($PSVersionTable.PSVersion) is not supported. wiqd requires PowerShell 7 or later. Install it with: winget install Microsoft.PowerShell")
    $global:LASTEXITCODE = 1
    # Under the `iex "& { $(irm ...) }"` web one-liner the installer body runs inside the
    # caller's interactive host, where `exit` would terminate the user's session. Only call
    # exit when running as a real on-disk script (pwsh -File / CI / wiqd update), detected by
    # a populated $PSCommandPath; otherwise fall back to `return` which unwinds only the block.
    if (-not [string]::IsNullOrEmpty($PSCommandPath)) { exit 1 }
    return
}

$ErrorActionPreference = 'Stop'

# PowerShell 7.3+ wraps native-command stderr writes into a terminating
# NativeCommandError when $ErrorActionPreference is 'Stop'. That converts
# benign npm/gh/winget warnings into installer crashes.
# Default to $false at script scope so every native call is judged solely
# by $LASTEXITCODE; Invoke-Native enforces this locally too. PowerShell 5.x
# / 7.0–7.2 ignore the variable, so the assignment is a safe no-op there.
$PSNativeCommandUseErrorActionPreference = $false
$UpdateResultPath = [Environment]::GetEnvironmentVariable('WIQD_UPDATE_RESULT_PATH')
$script:UpdateEulaStdio = $env:WIQD_UPDATE_EULA_STDIO
if ($null -ne $script:UpdateEulaStdio) {
    Remove-Item Env:\WIQD_UPDATE_EULA_STDIO -ErrorAction SilentlyContinue
}
$script:InstallerVersionExplicit = $PSBoundParameters.ContainsKey('Version')
if ($Channel) {
    if ($script:InstallerVersionExplicit) { throw '-Channel and -Version cannot be combined.' }
    $Version = $Channel.ToLowerInvariant()
    if ($Version -eq 'dev') { $Version = 'alpha' }
    $script:InstallerVersionExplicit = $true
}
$script:InstallerForceRequested = [bool]$Force
$script:InstallerBoundParameters = $PSBoundParameters

$script:InstallUrl = 'https://aka.ms/wiqd/install.ps1'

$MinNodeVersion = [version]"24.15.0"
$WiqdPackage = "@microsoft/wiqd"
$VSCodeExtensionId = "Microsoft.wiqd"

# The canonical public npm registry used only by explicit recovery paths and
# trusted copyable hints. Normal installer flows do not pin registry selection.
$script:PublicNpmRegistry = 'https://registry.npmjs.org/'

# Extra npm arguments appended to every global install. Empty by default, so a
# plain install honours whatever registry (corporate proxy, mirror) the machine
# is configured with. Declared here, in the shared area, so it is always an
# empty array in the 3P mirror where no setter ever runs.
$script:NpmRegistryArgs = @()

# Plugin results stay separate from
# core installation so optional failure is reported truthfully without rolling
# back a verified CLI.
$script:PluginInstallFailed = $false
$script:VSCodeInstallFailed = $false
$script:PluginInstallSucceeded = $false
$script:PluginNotices = @()
$script:PluginInstallSkipped = $false
$script:PluginInstallCancelled = $false
$script:FailedPluginHosts = @()


# Stamped by sync-version.ps1 — do not edit manually.
$script:WiqdVersion = "1.4.0"

# These terms describe only the installer's stamped release, not arbitrary candidates.
$script:WiqdEulaId = 'wiqd'
$script:WiqdEulaVersion = '2'


# nvm4w ships npm.ps1 which uses $MyInvocation.InvocationName to parse args.
# When called via & inside another script, InvocationName mismatches the parsed
# command text, corrupting the first argument (e.g. "install" → "pm install").
# Resolve npm.cmd (bypasses the .ps1 wrapper) once and reuse everywhere.
$npmCmd = Get-Command npm.cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $npmCmd) { $npmCmd = Get-Command npm -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 }
$script:NpmExe = if ($npmCmd) { $npmCmd.Source } else { $null }
$script:NodeExe = $null
$script:LastNpmErrorCode = $null
$script:LastNpmRegistry = $null
$script:LastNpmMissingSpec = $null

# ─────────────────────────────────────────────
# Helpers
# ─────────────────────────────────────────────

function Write-Step  { param($n, $total, $msg) Write-Host "[$n/$total] $msg" -ForegroundColor Yellow }
function Write-Ok    { param($msg) Write-Host " $msg" -ForegroundColor Green }
function Write-Info  { param($msg) Write-Host " $msg" -ForegroundColor White }
function Write-Warn  { param($msg) Write-Host " $msg" -ForegroundColor DarkYellow }
function Write-Err   { param($msg) Write-Host " ERROR: $msg" -ForegroundColor Red }
function Write-Hint  { param($msg) Write-Host " $msg" -ForegroundColor Gray }

function Test-CommandExists { param($cmd) $null -ne (Get-Command $cmd -ErrorAction SilentlyContinue) }

# Wraps a native-command invocation so callers can inspect $LASTEXITCODE
# instead of being killed by PowerShell's NativeCommandError wrapper. The
# script block must invoke a single native command;
# this helper does NOT catch CommandNotFoundException — callers needing
# that wrap with try/catch (e.g., the `wiqd --version` probes).
function Invoke-Native {
    param([Parameter(Mandatory)][scriptblock]$Command)

    # Restore-on-exit semantics for $PSNativeCommandUseErrorActionPreference:
    # detect whether the variable existed at this scope BEFORE we mutate it,
    # so we can either restore the prior value or remove the variable
    # afterwards. PowerShell 5.x / 7.0–7.2 don't read the variable; the
    # bookkeeping is harmless on those versions.
    $hadPrev = [bool](Get-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Local -ErrorAction SilentlyContinue)
    $prev = if ($hadPrev) { $PSNativeCommandUseErrorActionPreference } else { $null }
    $PSNativeCommandUseErrorActionPreference = $false

    # The wrapped command's exit status is reported ONLY through the returned
    # object's ExitCode/Failed fields; a handled non-zero (e.g. an npm registry
    # probe for a version that legitimately does not exist) must never leak into
    # the caller's global $LASTEXITCODE. Otherwise a later bare `exit`, or a
    # GitHub Actions `pwsh` step that ends on this call, would inherit that stray
    # code and fail even though every assertion passed. Snapshot the pre-call
    # value and restore it, so Invoke-Native is transparent to $LASTEXITCODE.
    $entryLastExitCode = $global:LASTEXITCODE

    try {
        $stdout   = [System.Collections.Generic.List[string]]::new()
        $stderr   = [System.Collections.Generic.List[string]]::new()
        $combined = [System.Collections.Generic.List[string]]::new()

        # 2>&1 merges native stderr into the success stream as ErrorRecord
        # objects. Inspect each pipeline item to separate them back out
        # while also preserving observed order in $combined.
        & $Command 2>&1 | ForEach-Object {
            if ($_ -is [System.Management.Automation.ErrorRecord]) {
                $line = $_.Exception.Message
                $stderr.Add($line)
                $combined.Add($line)
            } elseif ($null -ne $_) {
                $line = $_.ToString()
                $stdout.Add($line)
                $combined.Add($line)
            }
        }

        return [pscustomobject]@{
            StdOut   = $stdout.ToArray()
            StdErr   = $stderr.ToArray()
            Combined = $combined.ToArray()
            ExitCode = $LASTEXITCODE
            Failed   = ($LASTEXITCODE -ne 0)
        }
    } finally {
        if ($hadPrev) {
            $PSNativeCommandUseErrorActionPreference = $prev
        } else {
            Remove-Variable -Name PSNativeCommandUseErrorActionPreference -Scope Local -ErrorAction SilentlyContinue
        }
        $global:LASTEXITCODE = $entryLastExitCode
    }
}

function Test-WiqdUpdaterProcess {
    param(
        [string]$Name,
        [string]$CommandLine
    )

    if ([System.IO.Path]::GetFileName($Name) -notmatch '^(?i:node(?:\.exe)?)$') { return $false }
    if ($CommandLine -notmatch '(?i:[\\/](?:bin[\\/]wiqd\.js|dist[\\/]wiqd-cli\.cjs)(?:"|''|\s|$))') {
        return $false
    }
    return $CommandLine -match '(?i)(?:^|\s)update(?:\s|$)'
}

function Get-WiqdAncestorProcesses {
    $ancestors = [System.Collections.Generic.List[object]]::new()
    if ($IsWindows) {
        try {
            $currentId = $PID
            for ($depth = 0; $depth -lt 4; $depth++) {
                $current = Get-CimInstance Win32_Process -Filter "ProcessId=$currentId" -ErrorAction Stop
                if (-not $current -or -not $current.ParentProcessId) { break }
                $parent = Get-CimInstance Win32_Process -Filter "ProcessId=$($current.ParentProcessId)" -ErrorAction Stop
                if (-not $parent) { break }
                $ancestors.Add([pscustomobject]@{
                    Name = [string]$parent.Name
                    CommandLine = [string]$parent.CommandLine
                })
                $currentId = [int]$parent.ProcessId
            }
        } catch {
            return @()
        }
        return $ancestors.ToArray()
    }

    $currentId = $PID
    for ($depth = 0; $depth -lt 4; $depth++) {
        $parentResult = Invoke-Native { & ps -o ppid= -p $currentId }
        if ($parentResult.Failed) { break }
        $parentText = ($parentResult.StdOut -join '').Trim()
        $parentId = 0
        if (-not [int]::TryParse($parentText, [ref]$parentId) -or $parentId -le 0) { break }
        $nameResult = Invoke-Native { & ps -o comm= -p $parentId }
        $commandResult = Invoke-Native { & ps -o command= -p $parentId }
        if ($nameResult.Failed -or $commandResult.Failed) { break }
        $ancestors.Add([pscustomobject]@{
            Name = ($nameResult.StdOut -join '').Trim()
            CommandLine = ($commandResult.StdOut -join ' ').Trim()
        })
        $currentId = $parentId
    }
    return $ancestors.ToArray()
}

function Test-LegacyWiqdUpdaterInvocation {
    param(
        [bool]$ForceRequested = $script:InstallerForceRequested,
        [bool]$VersionWasExplicit = $script:InstallerVersionExplicit,
        [string]$ResultPath = $UpdateResultPath,
        [object[]]$Ancestors
    )

    if (-not $ForceRequested -or -not $VersionWasExplicit -or -not [string]::IsNullOrEmpty($ResultPath)) {
        return $false
    }
    if ($null -eq $Ancestors) { $Ancestors = @(Get-WiqdAncestorProcesses) }
    return @($Ancestors | Where-Object {
        Test-WiqdUpdaterProcess -Name ([string]$_.Name) -CommandLine ([string]$_.CommandLine)
    }).Count -gt 0
}

# native-plugin:start
function Get-WiqdPluginHostPath {
    param([string]$Cli)
    $override = [Environment]::GetEnvironmentVariable("$($Cli.ToUpperInvariant())_PATH")
    if ($override) { return $override }
    $command = Get-Command $Cli -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) { return $command.Source }
    return $null
}

function Invoke-WiqdPluginHost {
    param([string]$Cli, [string[]]$Arguments, [string]$ExecutablePath, [int]$TimeoutMs = 0, [switch]$CooperativeStop)
    $binary = if ($ExecutablePath) { $ExecutablePath } else { Get-WiqdPluginHostPath $Cli }
    if (-not $binary) { throw "$Cli is unavailable. Install the native host, then rerun the installer." }
    $start = [System.Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $binary
    $quoted = @($Arguments | ForEach-Object { '"' + $_.Replace('"', '\"') + '"' }) -join ' '
    $start.Arguments = $quoted
    if ([IO.Path]::GetExtension($binary) -in @('.cmd', '.bat')) {
        if ($binary -match '["%&|<>^!\r\n]') { throw 'Unsafe native host launcher path.' }
        $start.FileName = $env:ComSpec
        $start.Arguments = '/d /s /c ""' + $binary + '" ' + $quoted + '"'
    }
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.StandardOutputEncoding = [Text.Encoding]::UTF8
    $start.StandardErrorEncoding = [Text.Encoding]::UTF8
    $start.EnvironmentVariables['CI'] = 'true'
    $timeout = if ($TimeoutMs -gt 0) { $TimeoutMs } else { 60000 }
    $configured = if (-not $ExecutablePath) { [Environment]::GetEnvironmentVariable("WIQD_$($Cli.ToUpperInvariant())_TIMEOUT") }
    if ($configured -and ((-not [int]::TryParse($configured, [ref]$timeout)) -or $timeout -le 0)) {
        throw "Invalid WIQD_$($Cli.ToUpperInvariant())_TIMEOUT. Use a positive number of milliseconds."
    }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $start
    $started = $false
    try {
        $started = $process.Start()
        if (-not $CooperativeStop) { $process.StandardInput.Close() }
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        $timer = [Diagnostics.Stopwatch]::StartNew()
        while (-not $process.WaitForExit(100)) {
            if ($timer.ElapsedMilliseconds -ge $timeout) {
                $recovery = if ($CooperativeStop) { 'Inspect "opencode debug paths config" and WIQD ownership/lock state before retrying; never delete an unfamiliar lock.' } else { 'Let other plugin operations finish, then rerun this installer.' }
                $operation = if ($CooperativeStop) { 'OpenCode WIQD skill setup' } else { 'Plugin setup' }
                $failure = [TimeoutException]::new("$operation failed:`n  $Cli $($Arguments -join ' ')`nError: $Cli timed out.`n$recovery")
                $failure.Data['TimedOut'] = $true
                throw $failure
            }
        }
        $code = $process.ExitCode
        if ($code -in @(130, -1073741510)) { $code = 130 }
        return [pscustomobject]@{ ExitCode = $code; StdOut = $stdout.GetAwaiter().GetResult(); StdErr = $stderr.GetAwaiter().GetResult(); Command = "$Cli $($Arguments -join ' ')" }
    } finally {
        try {
            if ($started -and -not $process.HasExited -and $CooperativeStop) {
                # EOF lets the runtime settle its owned work and release its own lock
                # before the last-resort process-tree backstop.
                $process.StandardInput.Close()
                $null = $process.WaitForExit(10000)
            }
        } finally {
            if ($started -and -not $process.HasExited) {
                if ($PSVersionTable.PSVersion.Major -ge 7) { $process.Kill($true) }
                else { Invoke-Native { & taskkill /PID $process.Id /T /F } | Out-Null }
                $process.WaitForExit()
            }
            $process.Dispose()
        }
    }
}

function Get-WiqdPluginRecoveryGuidance {
    param([string]$Diagnostic)
    if ($Diagnostic -match '(?i)\b(EBUSY|EPERM|EACCES)\b|being used by another process|resource busy|file.*locked|access (is )?denied|permission denied|operation not permitted|os error (5|32)\b|ERROR_ACCESS_DENIED|ERROR_SHARING_VIOLATION|read-only file system') {
        return 'Plugin files may be locked or inaccessible. Close other running Copilot or Claude sessions, then retry from a regular terminal. If the error persists, check write access to the path reported above.'
    }
}

function Assert-WiqdPluginHostSuccess {
    param($Result, [string]$InventoryCli)
    if ($Result.ExitCode -ne 0) {
        $message = "Plugin setup failed:`n  $($Result.Command)`nError (exit $($Result.ExitCode)): $($Result.StdErr.Trim())`n$($Result.StdOut.Trim())"
        if ($Result.ExitCode -eq 130) { $message = "Plugin setup cancelled:`n  $($Result.Command)" }
        else {
            if ($InventoryCli) { $message += "`nCannot read $InventoryCli inventory. Inspect the native command output before retrying." }
            if ($Result.ExitCode -ne 124) {
                $guidance = Get-WiqdPluginRecoveryGuidance "$($Result.StdErr)`n$($Result.StdOut)"
                if ($guidance) { $message += "`n$guidance" }
            }
            $message += "`nResolve the reported error, then rerun this installer."
        }
        $failure = [InvalidOperationException]::new($message)
        $failure.Data['ExitCode'] = if ($Result.ExitCode -eq 130) { 130 } else { 1 }
        $failure.Data['TimedOut'] = $Result.ExitCode -eq 124
        throw $failure
    }
}

function ConvertFrom-WiqdMarketplaceList {
    param([string]$Cli, [string]$Text)
    $Text = $Text.TrimStart([char]0xFEFF)
    if ($Text.Trim() -notmatch '^\[') { throw 'Expected JSON marketplace array.' }
    $entries = @($Text | ConvertFrom-Json -ErrorAction Stop)
    foreach ($entry in $entries) {
        if ($entry -isnot [pscustomobject] -or $entry.name -isnot [string] -or -not $entry.name.Trim() -or $entry.name -match '[\s@]') { throw 'Invalid JSON marketplace entry.' }
        if ($Cli -eq 'copilot') {
            if ($entry.source -isnot [string] -or -not $entry.source.Trim()) { throw 'Invalid Copilot JSON marketplace entry.' }
            if ($entry.source -cmatch '^([^:\s]+): (.*)$') { $kind = $Matches[1]; $source = $Matches[2] }
            else { $kind = 'Unknown'; $source = $entry.source }
        } elseif ($Cli -eq 'claude') {
            switch -CaseSensitive ($entry.source) {
                'github' { $kind = 'GitHub'; $source = $entry.repo }
                'directory' { $kind = 'Directory'; $source = $entry.path }
                'url' { $kind = 'URL'; $source = $entry.url }
                default {
                    if ($entry.source -isnot [string] -or -not $entry.source.Trim()) { throw 'Invalid Claude JSON marketplace source.' }
                    $values = @('repo', 'path', 'url' | ForEach-Object { if ($entry.PSObject.Properties[$_]) { $entry.$_ } })
                    if ($values.Count -ne 1) { throw 'Unreadable Claude JSON marketplace source.' }
                    $kind = $entry.source; $source = $values[0]
                }
            }
        } else { throw 'Unknown inventory host.' }
        if ($source -isnot [string] -or -not $source.Trim() -or $source -match '[\r\n\x00]') { throw 'Invalid JSON marketplace source.' }
        [pscustomobject]@{ name = $entry.name; kind = $kind; source = $source }
    }
}

function ConvertFrom-WiqdNativePluginList {
    param([string]$Cli, [string]$Text)
    $Text = $Text.TrimStart([char]0xFEFF)
    if ($Text.Trim() -notmatch '^\[') { throw "Expected $Cli JSON plugin array." }
    $entries = @($Text | ConvertFrom-Json -ErrorAction Stop)
    foreach ($entry in $entries) {
        if ($entry -isnot [pscustomobject] -or $entry.version -isnot [string] -or -not $entry.version.Trim()) { throw "Invalid $Cli JSON plugin inventory." }
        if ($Cli -eq 'claude') {
            if ($entry.id -isnot [string] -or -not $entry.id.Trim() -or ($entry.PSObject.Properties['scope'] -and $entry.scope -isnot [string]) -or ($entry.PSObject.Properties['enabled'] -and $entry.enabled -isnot [bool])) { throw 'Invalid Claude JSON plugin inventory.' }
            $entry
        } elseif ($Cli -eq 'copilot') {
            if ($entry.name -isnot [string] -or -not $entry.name.Trim() -or $entry.name -match '[\s@]' -or $entry.marketplace -isnot [string] -or $entry.marketplace -match '[\s@]' -or $entry.enabled -isnot [bool] -or @('installed', 'live', 'builtin', 'external') -cnotcontains $entry.source) { throw 'Invalid Copilot JSON plugin inventory.' }
            $id = $entry.name
            if ($entry.marketplace) { $id += '@' + $entry.marketplace }
            [pscustomobject]@{ id = $id; version = $entry.version; localMarketplace = $entry.source -ceq 'live'; enabled = $entry.enabled; nativeSource = $entry.source }
        } else { throw 'Unknown inventory host.' }
    }
}

function Test-WiqdUnsupportedClaudePluginList {
    param($Result)
    $pattern = '\A(?:error:\s*)?unknown (?:command [''"]list[''"]|option [''"]--json[''"])\s*\z'
    return $Result.ExitCode -eq 1 -and -not $Result.StdOut -and $Result.StdErr.Trim() -match $pattern
}

function ConvertFrom-WiqdLegacyInventory {
    param([string]$Cli, [string]$Text, [switch]$Marketplaces, [switch]$AllowNoMatch)
    if ($Marketplaces) { ConvertFrom-WiqdMarketplacePresence $Text; return }
    $text = $Text.TrimStart([char]0xFEFF) -replace '\x1b\[[0-9;]*m', ''
    $lines = @($text -split '\r?\n' | Where-Object { $_.Trim() })
    if (-not $lines.Count -and -not $AllowNoMatch) { throw 'Blank legacy inventory.' }
    $entries = @()
    $current = $null
    foreach ($line in $lines) {
        $entry = $line.Trim() -replace '^[•·❯*>-]\s+', ''
        if ($entry -cmatch '^([A-Za-z0-9_.-]+@[A-Za-z0-9_.-]+|wiqd)(?=\s|$)') {
            $current = [pscustomobject]@{ id = $Matches[1]; inventorySource = 'text-presence' }
            $entries += $current
        } elseif ($entry -match '@wiqd(?=$|[^A-Za-z0-9_.-])') {
            throw 'Ambiguous marketplace consumer in text inventory.'
        } elseif ($Cli -eq 'claude' -and $current -and $entry -match '^Scope\s*:\s*(\S+)\s*$') {
            if ($current.scope -and $current.scope -cne $Matches[1]) { throw 'Conflicting Claude plugin scopes in text inventory.' }
            $current | Add-Member -NotePropertyName scope -NotePropertyValue $Matches[1] -Force
        } elseif ($Cli -ne 'claude' -or -not $current -or $line -notmatch '^\s+\S[^:]*:\s*.*$') {
            $current = $null
        }
    }
    if (-not $entries.Count -and ($AllowNoMatch -or $text.Trim() -match '^No plugins installed\.?$')) { return }
    if (-not $entries.Count) { throw 'No plugin identities found in text inventory.' }
    $entries
}

function ConvertFrom-WiqdMarketplacePresence {
    param([string]$Text)
    $text = $Text.TrimStart([char]0xFEFF) -replace '\x1b\[[0-9;]*m', ''
    $entries = @()
    $pending = ''
    foreach ($line in ($text -split '\r?\n')) {
        $entry = $line.Trim() -replace '^[•·❯*>-]\s+', ''
        if ($entry -match '^([A-Za-z0-9_.-]+)\s+\(Local:\s*(.+)\)$') {
            $entries += [pscustomobject]@{ name = $Matches[1]; kind = 'Local'; source = $Matches[2]; inventorySource = 'text-local' }
            $pending = ''
        } elseif ($entry -match '^([A-Za-z0-9_.-]+)$') {
            $pending = $Matches[1]
        } elseif ($pending -and $entry -match '^Source\s*:\s*Directory\s*\((.+)\)$') {
            $entries += [pscustomobject]@{ name = $pending; kind = 'Directory'; source = $Matches[1]; inventorySource = 'text-local' }
            $pending = ''
        } elseif ($entry) { $pending = '' }
    }
    if (@($entries | Where-Object { $_.source -match '[\x00-\x1f]' }).Count) { throw 'Invalid local marketplace source.' }
    foreach ($source in @('microsoft/wiqd', 'github/awesome-copilot')) {
        $pattern = '(?<![A-Za-z0-9_./:@\\+-])(?:(?:git\+)?https?://github\.com/|git@github\.com:)?' + [regex]::Escape($source) + '(?:\.git)?/?(?=$|[\s''"()<>,;])'
        if ($text -match $pattern) {
            $name = if ($source -eq 'microsoft/wiqd') { 'wiqd' } else { 'awesome-copilot' }
            $entries += [pscustomobject]@{ name = $name; kind = 'GitHub'; source = $source; inventorySource = 'text-presence' }
        }
    }
    if (-not $entries.Count -and $text.Trim() -match '^No marketplaces configured\.?$') { return }
    if (-not $entries.Count) { throw 'No known WIQD marketplace repository found in text inventory.' }
    $entries
}

function Get-WiqdNativeMarketplaceList {
    param([string]$Cli)
    $diagnostics = @()
    try {
        $result = Invoke-WiqdPluginHost $Cli @('plugin', 'marketplace', 'list', '--json')
        if ($result.ExitCode -ne 0 -and $result.ExitCode -notin @(124, 130)) {
            $diagnostics += "JSON inventory failed: $($result.Command) (exit $($result.ExitCode))`n$($result.StdErr.Trim())`n$($result.StdOut.Trim())"
            $result = Invoke-WiqdPluginHost $Cli @('plugin', 'marketplace', 'list')
            Assert-WiqdPluginHostSuccess $result $Cli
            try { ConvertFrom-WiqdMarketplacePresence $result.StdOut }
            catch { throw "$($result.Command): $($_.Exception.Message)`n$($result.StdOut)`n$($result.StdErr)" }
            return
        }
        Assert-WiqdPluginHostSuccess $result $Cli
        try { ConvertFrom-WiqdMarketplaceList $Cli $result.StdOut } catch { throw "$($result.Command): $($_.Exception.Message)`n$($result.StdOut)`n$($result.StdErr)" }
    } catch {
        foreach ($diagnostic in $diagnostics) { [Console]::Error.WriteLine($diagnostic) }
        throw
    }
}

function Get-WiqdStoredCopilotPlugins {
    $configRoot = if ($env:COPILOT_HOME) { $env:COPILOT_HOME } else { Join-Path $HOME '.copilot' }
    $registry = Join-Path $configRoot 'config.json'
    try {
        $file = Get-Item -LiteralPath $registry -Force -ErrorAction Stop
        if ($file.PSIsContainer -or $file.Length -gt 1048576) { throw 'Invalid registry file.' }
        $data = Get-Content -LiteralPath $registry -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
        if ($data -isnot [pscustomobject] -or $data.installed_plugins -isnot [array]) { throw 'Missing installed_plugins array.' }
        $ids = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        $entries = @(
            foreach ($record in $data.installed_plugins) {
                if ($record -isnot [pscustomobject] -or $record.name -isnot [string] -or -not $record.name.Trim() -or $record.name -match '[\s@]' -or $record.marketplace -isnot [string] -or $record.marketplace -match '[\s@]' -or $record.enabled -isnot [bool]) { throw 'Invalid registry entry.' }
                $id = $record.name
                if ($record.marketplace) { $id += '@' + $record.marketplace }
                if (-not $ids.Add($id)) { throw 'Duplicate registry identity.' }
                $entry = [ordered]@{ id = $id; enabled = $record.enabled; inventorySource = 'config' }
                if ($record.PSObject.Properties['version']) {
                    if ($record.version -isnot [string] -or -not $record.version.Trim()) { throw 'Invalid registry version.' }
                    $entry.version = $record.version
                }
                [pscustomobject]$entry
            }
        )
    } catch {
        # JSON parser diagnostics can contain authentication state from this file.
        throw 'Plugin setup failed: Cannot read a valid Copilot installed_plugins array from config.json. Check the Copilot configuration, then retry, or use -SkipPlugin to install only the CLI.'
    }
    $entries
}

function Get-WiqdNativePluginList {
    param([string]$Cli, [switch]$RequireNative, [switch]$AllowNoMatch)
    $diagnostics = @()
    try {
        $result = Invoke-WiqdPluginHost $Cli @('plugin', 'list', '--json')
        $jsonResult = $result
        if ($result.ExitCode -ne 0 -and $result.ExitCode -notin @(124, 130)) {
            $diagnostics += "JSON inventory failed: $($result.Command) (exit $($result.ExitCode))`n$($result.StdErr.Trim())`n$($result.StdOut.Trim())"
            $result = Invoke-WiqdPluginHost $Cli @('plugin', 'list')
            if ($result.ExitCode -eq 0) {
                try { ConvertFrom-WiqdLegacyInventory $Cli $result.StdOut -AllowNoMatch:$AllowNoMatch } catch { throw "$($result.Command): $($_.Exception.Message)`n$($result.StdOut)`n$($result.StdErr)" }
                return
            }
            if ($result.ExitCode -in @(124, 130)) { Assert-WiqdPluginHostSuccess $result $Cli }
        }
        if ($Cli -eq 'claude') {
            if (Test-WiqdUnsupportedClaudePluginList $jsonResult) {
                $registry = Join-Path $HOME '.claude/plugins/installed_plugins.json'
                if (-not (Test-Path -LiteralPath $registry)) { return }
                try {
                    $data = Get-Content -LiteralPath $registry -Raw | ConvertFrom-Json
                    if (-not $data.plugins -or $data.plugins -is [array] -or $data.plugins -isnot [pscustomobject]) { throw 'Invalid Claude plugin registry.' }
                    foreach ($property in $data.plugins.PSObject.Properties) {
                        if ($property.Value -isnot [array] -or $property.Value.Count -eq 0) { throw 'Incomplete Claude plugin registry.' }
                        foreach ($entry in $property.Value) {
                            if ($entry.version -isnot [string] -or $entry.scope -isnot [string]) { throw 'Incomplete Claude plugin registry.' }
                            [pscustomobject]@{ id = $property.Name; version = $entry.version; scope = $entry.scope }
                        }
                    }
                } catch { throw "$($result.Command): $($_.Exception.Message)`n$($result.StdErr)" }
                return
            }
        }
        if ($Cli -eq 'copilot' -and $result.ExitCode -ne 0 -and $result.ExitCode -notin @(124, 130) -and -not $RequireNative) {
            $diagnostics += "Native inventory failed: $($result.Command) (exit $($result.ExitCode))`n$($result.StdErr.Trim())`n$($result.StdOut.Trim())"
            Get-WiqdStoredCopilotPlugins
            return
        }
        Assert-WiqdPluginHostSuccess $result $Cli
        try { ConvertFrom-WiqdNativePluginList $Cli $result.StdOut } catch { throw "$($result.Command): $($_.Exception.Message)`n$($result.StdOut)`n$($result.StdErr)" }
    } catch {
        foreach ($diagnostic in $diagnostics) { [Console]::Error.WriteLine($diagnostic) }
        throw
    }
}

function Test-WiqdPluginSourcePath {
    param([string]$Source, [string]$Expected)
    try {
        $comparison = if ([IO.Path]::DirectorySeparatorChar -eq '\') { [StringComparison]::OrdinalIgnoreCase } else { [StringComparison]::Ordinal }
        return [string]::Equals([IO.Path]::GetFullPath($Source).TrimEnd([IO.Path]::DirectorySeparatorChar), [IO.Path]::GetFullPath($Expected).TrimEnd([IO.Path]::DirectorySeparatorChar), $comparison)
    }
    catch { return $false }
}

function Test-WiqdPublicPluginSource {
    param([string]$Source, [string]$Repository)
    $normalized = $Source.Trim().Replace('\', '/') -replace '^git\+', '' -replace '^https?://github\.com/', '' -replace '^git@github\.com:', '' -replace '\.git/?$', '' -replace '/$', ''
    if ($Repository) { return $normalized -eq $Repository }
    return $normalized -in @('microsoft/wiqd', 'github/awesome-copilot')
}

function Get-WiqdPluginTarget {
    param([string]$Cli, [switch]$Canonical)
    if ($Cli -eq 'copilot' -and -not $Canonical) {
        return [pscustomobject]@{ marketplace = 'awesome-copilot'; repository = 'github/awesome-copilot'; id = 'wiqd@awesome-copilot' }
    }
    if ($Cli -in @('copilot', 'claude')) {
        return [pscustomobject]@{ marketplace = 'wiqd'; repository = 'microsoft/wiqd'; id = 'wiqd@wiqd' }
    }
    throw 'Unknown plugin host.'
}

function Test-WiqdOwnedPluginSource {
    param([string]$Source)
    if ($env:WIQD_MARKETPLACE_DIR) { return $false }
    $root = Join-Path $HOME '.wiqd/marketplace/wiqd'
    if (-not (Test-WiqdPluginSourcePath $Source $root)) { return $false }
    try {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { return $false }
        foreach ($relative in @('.github/plugin/plugin.json', '.claude-plugin/plugin.json')) {
            $manifest = Join-Path $root $relative
            $current = $manifest
            while ($current) {
                $item = Get-Item -LiteralPath $current -Force -ErrorAction Stop
                if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
                $parent = [IO.Path]::GetDirectoryName($current)
                if ($parent -eq $current) { break }
                $current = $parent
            }
            if ((Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json).name -cne 'wiqd') { return $false }
        }
        return $true
    } catch { return $false }
}

function Test-WiqdPluginCache {
    param([string]$Cli)
    if ($Cli -eq 'copilot') {
        foreach ($marketplace in @('wiqd', 'awesome-copilot')) {
            if (Test-Path -LiteralPath (Join-Path $HOME ".copilot/installed-plugins/$marketplace/wiqd") -PathType Container) { return $true }
        }
        return $false
    }
    $cache = Join-Path $HOME '.claude/plugins/cache/wiqd/wiqd'
    return Test-Path -LiteralPath $cache -PathType Container
}

function Get-WiqdPluginInventory {
    param([switch]$AllowUnknown, [string]$InstallCli)
    $legacy = if ($env:WIQD_MARKETPLACE_DIR) { $env:WIQD_MARKETPLACE_DIR } else { Join-Path $HOME '.wiqd/marketplace/wiqd' }
    $hosts = if ($InstallCli) { @($InstallCli) } else { @('copilot', 'claude') }
    foreach ($cli in $hosts) {
        if (-not (Get-WiqdPluginHostPath $cli)) {
            if (Test-WiqdPluginCache $cli) { throw "$cli is unavailable but a WIQD plugin cache exists. Restore the host to inspect native plugin inventory before retrying." }
            continue
        }
        $readErrors = @()
        if (-not $AllowUnknown) { $markets = @(Get-WiqdNativeMarketplaceList $cli) }
        try { $plugins = @(Get-WiqdNativePluginList $cli -AllowNoMatch:($AllowUnknown -and $InstallCli -eq $cli)) } catch {
            if (-not $AllowUnknown -or $_.Exception.Data['ExitCode'] -eq 130 -or $_.Exception.Data['TimedOut']) { throw }
            $plugins = @(); $readErrors += $_.Exception.Message
        }
        if ($AllowUnknown -and $InstallCli -ceq $cli -and -not $readErrors.Count) {
            $wiqd = @($plugins | Where-Object { $_.id -ceq 'wiqd' -or $_.id -clike 'wiqd@*' })
            $legacyTarget = @($wiqd | Where-Object { $_.id -ceq 'wiqd@wiqd' })
            if ($legacyTarget.Count -eq 0) {
                $duplicate = @($wiqd | Where-Object { $_.id -ceq (Get-WiqdPluginTarget $cli).id }).Count -gt 1
                $publicError = if ($duplicate) { 'Requested WIQD plugin identity is duplicated.' } else { '' }
                $unknown = @($wiqd | Where-Object { $_.id -ceq 'wiqd' }).Count -gt 0
                $warnCoexistence = $cli -eq 'copilot' -and @($wiqd | Where-Object { $_.id -cne 'wiqd@awesome-copilot' }).Count -gt 0
                [pscustomobject]@{ cli = $cli; state = 'absent'; publicState = 'absent'; publicError = $publicError; destination = Get-WiqdPluginTarget $cli; canonical = $false; marketplaces = @(); plugins = $plugins; skipMarketplace = $cli -eq 'copilot'; inventoryUnknown = $unknown; warnCoexistence = $warnCoexistence }
                return
            }
        }
        if ($AllowUnknown) {
            try { $markets = @(Get-WiqdNativeMarketplaceList $cli) } catch {
                if ($_.Exception.Data['ExitCode'] -eq 130 -or $_.Exception.Data['TimedOut']) { throw }
                $markets = @(); $readErrors += $_.Exception.Message
            }
        }
        $destination = Get-WiqdPluginTarget $cli
        $wiqd = @($plugins | Where-Object { $_.id -ceq 'wiqd' -or $_.id -clike 'wiqd@*' })
        $legacyTarget = @($wiqd | Where-Object { $_.id -ceq 'wiqd@wiqd' })
        if ($readErrors.Count) {
            foreach ($message in $readErrors) { [Console]::Error.WriteLine($message) }
            $publicError = if ($cli -eq 'copilot' -and $legacyTarget.Count -gt 0) { 'Existing canonical Copilot WIQD deployment is not a unique enabled installed plugin with verified microsoft/wiqd provenance.' } else { '' }
            [pscustomobject]@{ cli = $cli; state = 'unknown'; publicState = 'unknown'; publicError = $publicError; destination = $destination; canonical = $false; marketplaces = $markets; plugins = $plugins; inventoryUnknown = $true }
            continue
        }
        $legacyBinding = @($markets | Where-Object { $_.name -ceq 'wiqd' })
        $canonical = $cli -ceq 'copilot' -and $wiqd.Count -eq 1 -and $legacyTarget.Count -eq 1 -and $legacyTarget[0].nativeSource -ceq 'installed' -and $legacyTarget[0].enabled -eq $true -and $legacyBinding.Count -eq 1 -and $legacyBinding[0].kind -ceq 'GitHub' -and (Test-WiqdPublicPluginSource $legacyBinding[0].source 'microsoft/wiqd')
        if ($canonical) { $destination = Get-WiqdPluginTarget $cli -Canonical }
        $relevant = @($markets | Where-Object { $_.name -ceq 'wiqd' -or $_.name -ceq $destination.marketplace -or @($wiqd | ForEach-Object { $_.id -replace '^wiqd@', '' }) -ccontains $_.name -or (Test-WiqdPublicPluginSource $_.source) -or (Test-WiqdPluginSourcePath $_.source $legacy) })
        $binding = @($markets | Where-Object { $_.name -ceq $destination.marketplace })
        $target = @($wiqd | Where-Object { $_.id -ceq $destination.id })
        $presenceOnly = @($markets | Where-Object { $_.inventorySource -ceq 'text-presence' }).Count -gt 0
        $local = @($relevant | Where-Object { $_.kind -in @('Local', 'Directory') -or (Test-WiqdPluginSourcePath $_.source $legacy) })
        $state = 'absent'
        $reason = ''
        $targetError = ''
        if ($binding.Count -gt 1 -or $target.Count -gt 1) { $targetError = 'Requested WIQD plugin or marketplace identity is duplicated.' }
        elseif ($binding.Count -eq 1) {
            if ($binding[0].kind -ceq 'GitHub' -and (Test-WiqdPublicPluginSource $binding[0].source $destination.repository)) { $state = 'selected' }
            else { $targetError = "marketplace '$($destination.marketplace)' points to $($binding[0].source | ConvertTo-Json -Compress)." }
        }
        if ($local.Count -gt 0) {
            $state = 'conflict'
            $reason = 'Local WIQD plugin ownership cannot be verified.'
            if ($local.Count -eq 1 -and $legacyBinding.Count -eq 1 -and $local[0].name -ceq 'wiqd' -and $local[0].kind -cin @('Local', 'Directory') -and $legacyTarget.Count -eq 1 -and (Test-WiqdOwnedPluginSource $local[0].source)) {
                if (@($plugins | Where-Object { $_.id -clike '*@wiqd' -and $_.id -cne 'wiqd@wiqd' }).Count -gt 0) { $reason = "Other plugins also use marketplace 'wiqd'." }
                elseif (@($plugins | Where-Object { $_.inventorySource -eq 'config' }).Count -gt 0) { $reason = 'Stored plugin inventory cannot verify all consumers; native inventory is required for local migration.' }
                else { $state = 'local'; if ($cli -eq 'claude') { $targetError = '' } }
            }
        }
        if (@($wiqd | Where-Object { $_.id -ceq 'wiqd' -or @($markets.name) -cnotcontains ($_.id -replace '^wiqd@', '') }).Count -gt 0) {
            $state = 'conflict'; $reason = 'WIQD plugin marketplace identity is missing or ambiguous.'
        }
        if ($cli -eq 'claude' -and @($target | Where-Object { $_.scope -cne 'user' }).Count -gt 0) {
            $targetError = 'Claude WIQD scope is not user or cannot be determined.'
            if ($state -eq 'local') { $state = 'conflict'; $reason = $targetError }
        }
        $publicState = $state
        $publicError = $targetError
        if ($cli -eq 'claude' -and $local.Count -eq 0 -and $target.Count -eq 1 -and $target[0].inventorySource -eq 'text-presence' -and -not $target[0].scope -and $binding.Count -eq 1 -and $binding[0].kind -ceq 'GitHub' -and (Test-WiqdPublicPluginSource $binding[0].source $destination.repository)) {
            $publicError = ''
        }
        if ($cli -eq 'copilot') {
            $publicError = ''
            if ($state -eq 'conflict' -and $local.Count -eq 1 -and $local[0].name -ceq $destination.marketplace) { $publicState = 'coexist' }
        }
        if ($legacyTarget.Count -gt 1) { $publicError = 'Existing canonical Copilot WIQD deployment is not a unique enabled installed plugin with verified microsoft/wiqd provenance. No plugin changes were made.' }
        elseif ($cli -eq 'claude' -and $legacyBinding.Count -gt 1) { $publicError = 'Requested WIQD plugin or marketplace identity is duplicated.' }
        $remote = $legacyBinding.Count -eq 1 -and $legacyBinding[0].kind -ceq 'GitHub' -and (Test-WiqdPublicPluginSource $legacyBinding[0].source 'microsoft/wiqd')
        if ($cli -eq 'copilot' -and ($legacyBinding.Count -gt 0 -or $legacyTarget.Count -gt 0) -and $state -ne 'local') {
            $publicState = 'coexist'
            if ($canonical) { $publicState = 'preserve' }
        } elseif ($cli -eq 'claude' -and $remote -and $legacyTarget.Count -eq 1 -and $legacyTarget[0].scope -ceq 'user' -and -not $publicError) { $publicState = 'preserve' }
        if ($cli -eq 'copilot' -and $legacyTarget.Count -gt 0 -and $state -ne 'local' -and -not $canonical -and -not $publicError) { $publicError = 'Existing canonical Copilot WIQD deployment is not a unique enabled installed plugin with verified microsoft/wiqd provenance. No plugin changes were made.' }
        $identityUnknown = @($wiqd | Where-Object { $_.id -ceq 'wiqd' -or ($_.id -cne 'wiqd@wiqd' -and @($markets.name) -cnotcontains ($_.id -replace '^wiqd@', '')) }).Count -gt 0
        if ($identityUnknown) { $publicState = 'conflict' }
        $inventoryUnknown = $false
        if ($AllowUnknown -and $identityUnknown -and -not $publicError) { $inventoryUnknown = $true }
        if ($wiqd.Count -gt 0 -and $presenceOnly -and $binding.Count -eq 0 -and $state -ne 'local' -and $publicState -notin @('preserve', 'conflict') -and -not $publicError) {
            if (-not $AllowUnknown) { throw "Cannot establish absence of the requested $cli marketplace from presence-only text inventory." }
            $inventoryUnknown = $true
        }
        $warnCoexistence = $publicState -eq 'coexist' -and -not ($cli -eq 'copilot' -and ($target.Count -eq 1 -or $remote))
        [pscustomobject]@{ cli = $cli; state = $state; publicState = $publicState; publicError = $publicError; warnCoexistence = $warnCoexistence; destination = $destination; canonical = $canonical; marketplaces = $markets; plugins = $plugins; reason = $reason; targetError = $targetError; inventoryUnknown = $inventoryUnknown }
    }
}

function Get-WiqdPluginRecovery {
    param($Current, [switch]$AfterUninstall)
    $cli = $Current.cli
    $destination = Get-WiqdPluginTarget $cli
    $legacy = if ($env:WIQD_MARKETPLACE_DIR) { $env:WIQD_MARKETPLACE_DIR } else { Join-Path $HOME '.wiqd/marketplace/wiqd' }
    $wiqd = @($Current.plugins | Where-Object { $_.id -ceq 'wiqd' -or $_.id -clike 'wiqd@*' })
    $markets = @($Current.marketplaces | Where-Object { $_.name -ceq 'wiqd' -or $_.name -ceq $destination.marketplace -or @($wiqd | ForEach-Object { $_.id -replace '^wiqd@', '' }) -ccontains $_.name -or (Test-WiqdPublicPluginSource $_.source) -or (Test-WiqdPluginSourcePath $_.source $legacy) })
    $plugins = @($Current.plugins | Where-Object { $_.id -ceq 'wiqd' -or $_.id -clike 'wiqd@*' -or @($markets.name) -ccontains ($_.id -replace '^.*@', '') })
    $lines = @()
    foreach ($market in $markets) { $lines += "Marketplace: $($market.name | ConvertTo-Json -Compress) ($($market.source | ConvertTo-Json -Compress))" }
    $lines += "Affected plugins: $(if ($plugins.Count) { (@($plugins | ForEach-Object { $_.id | ConvertTo-Json -Compress }) -join ', ') } else { 'none' })"
    $lines += 'Inspect the current setup:'
    $lines += "  $cli plugin list --json"
    $lines += "  $cli plugin marketplace list --json"
    $lines += 'Only the verified WIQD-owned local marketplace with WIQD as its sole plugin can be migrated.'
    $lines += 'Other plugins and marketplaces are preserved. Keep your local source files.'
    $lines += 'Resolve the reported ownership or binding issue, then retry; use -SkipPlugin to install only the CLI.'
    $lines -join "`n"
}

function Get-WiqdCanonicalPluginRefusal {
    param($Current)
    "Cannot install WIQD: Existing canonical Copilot WIQD deployment is not a unique enabled installed plugin with verified microsoft/wiqd provenance. No plugin changes were made. Existing state was not replaced.`n$(Get-WiqdPluginRecovery $Current)"
}

function Assert-WiqdPluginInventory {
    param([object[]]$Inventory, [bool]$Internal, [string]$Cli)
    foreach ($entry in $Inventory) {
        if (-not $Internal -and $entry.cli -ne $Cli) { continue }
        $state = if ($Internal) { $entry.state } else { $entry.publicState }
        $targetError = if ($Internal) { '' } else { $entry.publicError }
        if ($state -eq 'conflict' -or $targetError) {
            if (-not $Internal -and $entry.cli -eq 'copilot' -and @($entry.plugins | Where-Object { $_.id -ceq 'wiqd@wiqd' }).Count -gt 0) { throw (Get-WiqdCanonicalPluginRefusal $entry) }
            $destination = if ($entry.destination) { $entry.destination } else { Get-WiqdPluginTarget $entry.cli }
            if ($targetError) { throw "Cannot install WIQD: $targetError Expected $($destination.repository). Existing state was not replaced.`n$(Get-WiqdPluginRecovery $entry)" }
            throw "Cannot replace the existing WIQD plugin setup in $($entry.cli).`nReason: $($entry.reason)`n$(Get-WiqdPluginRecovery $entry)"
        }
    }
}

function Invoke-WiqdPluginMutation {
    param([string]$Cli, [string[]]$Arguments)
    for ($attempt = 0; $attempt -lt 3; $attempt += 1) {
        $result = Invoke-WiqdPluginHost $Cli $Arguments
        if ($result.ExitCode -in @(0, 124, 130) -or $result.StdErr -notmatch '(?i)EBUSY|EPERM|EACCES|being used by another process|resource busy|file.*locked') { break }
        if ($attempt -lt 2) { Start-Sleep -Milliseconds (200 * [Math]::Pow(2, $attempt)) }
    }
    Assert-WiqdPluginHostSuccess $result
}

function Move-WiqdLegacyPlugin {
    param($Current, [bool]$Internal, [ref]$MigrationStarted)
    $fresh = if ($Internal) { @(Get-WiqdPluginInventory) } else { @(Get-WiqdPluginInventory -InstallCli $Current.cli) }
    $changed = "Plugin configuration changed during setup ($($Current.cli)).`nThis migration stopped before uninstalling the old local WIQD plugin.`nLet other plugin operations finish, then rerun this installer."
    try { Assert-WiqdPluginInventory $fresh $Internal $Current.cli } catch { throw $changed }
    $rechecked = @($fresh | Where-Object { $_.cli -eq $Current.cli })
    if ($rechecked.Count -ne 1 -or $rechecked[0].state -ne 'local' -or (ConvertTo-Json -InputObject $rechecked[0] -Depth 20 -Compress) -cne (ConvertTo-Json -InputObject $Current -Depth 20 -Compress)) { throw $changed }
    [Console]::Error.WriteLine("Migrating the old local WIQD plugin 'wiqd@wiqd' in $($Current.cli)...")
    [Console]::Error.WriteLine("Uninstalling the old local plugin 'wiqd@wiqd'...")
    $MigrationStarted.Value = $true
    Invoke-WiqdPluginMutation $Current.cli @('plugin', 'uninstall', 'wiqd@wiqd')
    if ($Internal) {
        try {
            $remaining = @(Get-WiqdNativePluginList $Current.cli -RequireNative)
            $sources = @(Get-WiqdNativeMarketplaceList $Current.cli)
        } catch {
            if ($_.Exception.Data['ExitCode'] -eq 130) { throw }
            throw "Migration of the old local WIQD plugin 'wiqd@wiqd' stopped in $($Current.cli).`nCurrent plugin state: unknown.`n$($_.Exception.Message)`nThe installer has not removed the old marketplace.`nCheck the current setup:`n  $($Current.cli) plugin list --json`n  $($Current.cli) plugin marketplace list --json`nResolve the reported error, then rerun this installer."
        }
        $owned = @($Current.marketplaces | Where-Object { $_.name -ceq 'wiqd' })
        $consumers = @($remaining | Where-Object { $_.id -clike '*@wiqd' })
        $retainedLivePlugin = $Current.cli -ceq 'copilot' -and $consumers.Count -eq 1 -and $consumers[0].id -ceq 'wiqd@wiqd' -and $consumers[0].localMarketplace -eq $true -and $consumers[0].enabled -eq $false
        $reasons = @()
        if ($consumers.Count -gt 0 -and -not $retainedLivePlugin) { $reasons += "Plugins still reference marketplace 'wiqd'." }
        if ((ConvertTo-Json -InputObject $sources -Depth 20 -Compress) -cne (ConvertTo-Json -InputObject $Current.marketplaces -Depth 20 -Compress)) { $reasons += 'Marketplace registrations changed during setup.' }
        if (-not (Test-WiqdOwnedPluginSource $owned[0].source)) { $reasons += 'The old local source can no longer be verified as WIQD-owned.' }
        if ($reasons.Count) {
            $targets = @($remaining | Where-Object { $_.id -ceq 'wiqd@wiqd' })
            $state = if ($targets.Count -eq 0) { 'uninstalled' } elseif ($targets.Count -eq 1 -and $targets[0].enabled -eq $false) { 'disabled' } else { 'still installed' }
            $currentState = [pscustomobject]@{ cli = $Current.cli; plugins = $remaining; marketplaces = $sources }
            throw "Migration of the old local WIQD plugin 'wiqd@wiqd' stopped in $($Current.cli).`nCurrent plugin state: $state.`nReason: $($reasons -join ' ')`nThe installer has not removed the old marketplace.`n$(Get-WiqdPluginRecovery $currentState -AfterUninstall)"
        }
    }
    [Console]::Error.WriteLine("Removing the old local marketplace 'wiqd' in $($Current.cli)...")
    $result = Invoke-WiqdPluginHost $Current.cli @('plugin', 'marketplace', 'remove', 'wiqd')
    Assert-WiqdPluginHostSuccess $result
}

function Invoke-WiqdPublicInventoryFallback {
    param([string]$Cli, $Current)
    $destination = Get-WiqdPluginTarget $Cli
    $warning = 'Warning: Could not inspect existing WIQD plugins. Legacy migration was skipped. Attempting installation from the selected marketplace; duplicate active plugins may exist. Inspect host plugin settings before use.'
    if ($Cli -eq 'claude' -and $Current -and -not $Current.inventoryUnknown) {
        $warning = 'Warning: Existing Claude WIQD setup was not migrated. Attempting native marketplace registration from microsoft/wiqd and plugin installation. If a command fails, fix the reported cause and rerun this installer.'
    }
    if ($Cli -eq 'copilot' -and $Current -and @($Current.plugins | Where-Object { $_.id -ceq 'wiqd@wiqd' }).Count -gt 0) {
        throw (Get-WiqdCanonicalPluginRefusal $Current)
    }
    $targets = @($Current.plugins | Where-Object { $_.id -ceq $destination.id })
    if ($targets.Count -gt 1) { throw 'Requested WIQD plugin identity is duplicated.' }
    if ($Cli -eq 'claude' -and @($targets | Where-Object { $_.scope -and $_.scope -cne 'user' }).Count -gt 0) { throw 'Claude WIQD scope is not user. Existing state was not replaced.' }
    [Console]::Error.WriteLine($warning)
    if ($Cli -eq 'claude') { Invoke-WiqdPluginMutation $Cli @('plugin', 'marketplace', 'add', $destination.repository) }
    $verb = if ($Cli -eq 'copilot' -and $targets.Count -eq 1) { 'update' } else { 'install' }
    Invoke-WiqdPluginMutation $Cli @('plugin', $verb, $destination.id)
    $hostLabel = if ($Cli -eq 'copilot') { 'Copilot' } else { 'Claude' }
    $result = if ($verb -eq 'update') { 'updated' } else { 'installed' }
    [pscustomobject]@{ ExitCode = 0; Failed = $false; Combined = @("WIQD plugin $result (${Cli}): $($destination.id). Check $hostLabel plugin settings for duplicate WIQD plugins.", $warning) }
}

function Invoke-WiqdPluginHelper {
    param([string[]]$Arguments)
    $warnings = @()
    $allowMigrationSkip = $false
    $migrationStarted = $false
    try {
        if (-not $Arguments -or $Arguments.Count -eq 0) {
            return [pscustomobject]@{ ExitCode = 2; Failed = $true; Combined = @('Expected install [--cli copilot|claude], check, or migrate.') }
        }
        $operation = $Arguments[0]
        $cli = 'copilot'
        $allowMigrationSkip = $operation -cin @('check', 'migrate') -and $Arguments.Count -eq 2 -and $Arguments[1] -ceq '--allow-migration-skip'
        if ($operation -notin @('install', 'check', 'migrate') -or ($Arguments.Count -ne 1 -and -not $allowMigrationSkip -and -not ($operation -eq 'install' -and $Arguments.Count -eq 3 -and $Arguments[1] -ceq '--cli' -and $Arguments[2] -cin @('copilot', 'claude')))) {
            return [pscustomobject]@{ ExitCode = 2; Failed = $true; Combined = @('Expected install [--cli copilot|claude], check, or migrate.') }
        }
        if ($Arguments.Count -eq 3) { $cli = $Arguments[2] }
        if ($operation -eq 'install') {
            foreach ($probe in @(@('--version'), @('plugin', 'marketplace', '--help'))) {
                $result = Invoke-WiqdPluginHost $cli $probe
                Assert-WiqdPluginHostSuccess $result
            }
        }
        $installCli = if ($operation -eq 'install') { $cli } else { '' }
        try { $inventory = @(Get-WiqdPluginInventory -AllowUnknown:($operation -eq 'install') -InstallCli $installCli) } catch {
            if ($operation -ne 'install' -or $_.Exception.Data['ExitCode'] -eq 130 -or $_.Exception.Data['TimedOut']) { throw }
            [Console]::Error.WriteLine($_.Exception.Message)
            return Invoke-WiqdPublicInventoryFallback $cli
        }
        if ($operation -eq 'install') {
            $current = @($inventory | Where-Object { $_.cli -eq $cli }) | Select-Object -First 1
            $destination = if ($current.canonical) { Get-WiqdPluginTarget $cli -Canonical } else { Get-WiqdPluginTarget $cli }
            $selected = @($current.plugins | Where-Object { $_.id -ceq $destination.id })
            if ($selected.Count -gt 1) { throw 'Requested WIQD plugin identity is duplicated.' }
            if ($cli -eq 'claude' -and @($selected | Where-Object { $_.scope -and $_.scope -cne 'user' }).Count -gt 0) { throw 'Claude WIQD scope is not user. Existing state was not replaced.' }
            if ($current.inventoryUnknown) { return Invoke-WiqdPublicInventoryFallback $cli $current }
            if ($cli -eq 'claude' -and $selected.Count -eq 1 -and $current.state -ne 'local' -and $current.publicState -ne 'preserve' -and ($current.state -ne 'selected' -or $current.publicError)) {
                return Invoke-WiqdPublicInventoryFallback $cli $current
            }
        }
        $internal = $operation -ne 'install'
        Assert-WiqdPluginInventory $inventory $internal $cli
        $targets = @($inventory | Where-Object { $_.state -eq 'local' -and ($internal -or $_.cli -eq $cli) })
        foreach ($current in $targets) {
            $result = Invoke-WiqdPluginHost $current.cli @('plugin', 'marketplace', '--help')
            Assert-WiqdPluginHostSuccess $result
        }
        if ($operation -ne 'check') {
            foreach ($current in $targets) { Move-WiqdLegacyPlugin $current $internal ([ref]$migrationStarted) }
        }
        if ($operation -eq 'install') {
            $current = @($inventory | Where-Object { $_.cli -eq $cli }) | Select-Object -First 1
            $destination = if ($current.canonical) { Get-WiqdPluginTarget $cli -Canonical } else { Get-WiqdPluginTarget $cli }
            if ($current.publicState -eq 'preserve' -or ($cli -eq 'claude' -and $current.state -eq 'selected' -and -not $current.publicError -and @($current.plugins | Where-Object { $_.id -ceq 'wiqd@wiqd' }).Count -eq 1)) {
                if ($cli -eq 'copilot') {
                    [Console]::Error.WriteLine('Updating WIQD from microsoft/wiqd in copilot...')
                    Invoke-WiqdPluginMutation $cli @('plugin', 'update', 'wiqd@wiqd')
                    return [pscustomobject]@{ ExitCode = 0; Failed = $false; Combined = @('WIQD plugin ready (copilot): wiqd@wiqd from microsoft/wiqd.') }
                }
                [Console]::Error.WriteLine('Updating WIQD from microsoft/wiqd in claude...')
                Invoke-WiqdPluginMutation $cli @('plugin', 'update', 'wiqd@wiqd')
                return [pscustomobject]@{ ExitCode = 0; Failed = $false; Combined = @('WIQD plugin ready (claude): wiqd@wiqd from microsoft/wiqd.') }
            }
            $warnings = @()
            if ($targets.Count -eq 0 -and $cli -eq 'copilot' -and @($current.plugins | Where-Object { $_.id -ceq 'wiqd@wiqd' }).Count -eq 1 -and @($current.plugins | Where-Object { $_.id -ceq 'wiqd@awesome-copilot' }).Count -eq 1) {
                [Console]::Error.WriteLine('Warning: Both wiqd@wiqd and wiqd@awesome-copilot are installed in Copilot; duplicate active plugins may coexist. Check Copilot plugin settings.')
            } elseif ($current.warnCoexistence) {
                $warnings += "Warning: Other WIQD plugins in $cli are left untouched; duplicate active plugins may coexist. Inspect host plugin settings."
            }
            foreach ($warning in $warnings) { [Console]::Error.WriteLine($warning) }
            if ($cli -eq 'claude') {
                Invoke-WiqdPluginMutation $cli @('plugin', 'marketplace', 'add', $destination.repository)
            }
            $verb = if ($targets.Count -eq 0 -and @($current.plugins | Where-Object { $_.id -ceq $destination.id }).Count -gt 0) { 'update' } else { 'install' }
            $progress = if ($verb -eq 'update') { 'Updating' } else { 'Installing' }
            [Console]::Error.WriteLine("$progress WIQD from $($destination.repository) in ${cli}...")
            Invoke-WiqdPluginMutation $cli @('plugin', $verb, $destination.id)
            return [pscustomobject]@{ ExitCode = 0; Failed = $false; Combined = @("WIQD plugin ready ($cli): $($destination.id) from $($destination.repository).") + $warnings }
        }
        return [pscustomobject]@{ ExitCode = 0; Failed = $false; Combined = @(); Inventory = $inventory }
    } catch {
        $code = if ($_.Exception.Data['ExitCode'] -eq 130) { 130 } else { 1 }
        if ($allowMigrationSkip -and -not $migrationStarted -and $code -ne 130 -and -not $_.Exception.Data['TimedOut']) { $code = 3 }
        return [pscustomobject]@{ ExitCode = $code; Failed = $true; Combined = @($_.Exception.Message) + $warnings }
    }
}
# native-plugin:end

# opencode-skills:start
function Invoke-WiqdOpenCodeInstall {
    try {
        $probe = Invoke-WiqdPluginHost 'opencode' @('debug', 'paths', 'config')
        if ($probe.ExitCode -ne 0) {
            return [pscustomobject]@{
                ExitCode = $(if ($probe.ExitCode -eq 130) { 130 } else { 1 })
                Failed = $true
                Combined = @('OpenCode config discovery failed: opencode debug paths config.', $probe.StdErr, $probe.StdOut)
            }
        }
        $tar = Get-Command tar -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $tar) {
            throw 'OpenCode WIQD skill setup requires an existing tar executable on PATH. Install that prerequisite separately, then rerun this installer.'
        }
        $runtime = @'
// opencode-runtime:start
import {
  constants,
  copyFileSync,
  existsSync,
  fstatSync,
  lstatSync,
  mkdirSync,
  mkdtempSync,
  openSync,
  closeSync,
  readFileSync,
  readdirSync,
  renameSync,
  rmSync,
  writeFileSync,
} from 'node:fs';
import { createHash } from 'node:crypto';
import { Buffer } from 'node:buffer';
import console from 'node:console';
import { dirname, isAbsolute, join, relative, resolve } from 'node:path';
import process from 'node:process';
import { execFile, spawn } from 'node:child_process';
import { clearTimeout, setTimeout } from 'node:timers';
import { isDeepStrictEqual, TextDecoder } from 'node:util';
import { gunzipSync } from 'node:zlib';

const source = 'https://codeload.github.com/microsoft/wiqd/tar.gz/refs/heads/main';
const member = 'wiqd-main/plugins/wiqd/skills/wiqd';
const markerName = '.wiqd-opencode.json';
const schemaVersion = 'wiqd-opencode-skills/v1';
export const OPENCODE_SKILL_REPOSITORY = 'microsoft/wiqd';
const maxBytes = 64 * 1024 * 1024;
const digest = (bytes) => createHash('sha256').update(bytes).digest('hex');
const present = (path) => {
  try {
    lstatSync(path);
    return true;
  } catch (error) {
    if (error.code === 'ENOENT') return false;
    throw error;
  }
};

function assertDirectoryChain(path) {
  for (let current = resolve(path); ; current = dirname(current)) {
    if (present(current)) {
      const stat = lstatSync(current);
      if (stat.isSymbolicLink() || !stat.isDirectory()) {
        throw new Error(`OpenCode setup refuses a linked or non-directory path: ${current}`);
      }
    }
    if (dirname(current) === current) break;
  }
}

function snapshot(root) {
  const files = new Map();
  const directories = [];
  let bytes = 0;
  function visit(directory) {
    for (const entry of readdirSync(directory).sort()) {
      const path = join(directory, entry);
      const name = relative(root, path).replaceAll('\\', '/');
      const stat = lstatSync(path);
      if (stat.isSymbolicLink()) throw new Error(`OpenCode skill contains a link: ${name}`);
      if (stat.isDirectory()) {
        directories.push(name);
        visit(path);
      } else if (stat.isFile() && stat.nlink === 1) {
        if (name === markerName) continue;
        bytes += stat.size;
        if (bytes > maxBytes || files.size >= 2000) {
          throw new Error('OpenCode skill exceeds the supported size or file-count limit.');
        }
        files.set(name, digest(readFileSync(path)));
      } else {
        throw new Error(`OpenCode skill contains a non-regular or shared file: ${name}`);
      }
    }
  }
  visit(root);
  return { files: Object.fromEntries(files), directories };
}

function inspectOwnedSkill(destination) {
  if (!present(destination)) return null;
  assertDirectoryChain(destination);
  const marker = join(destination, markerName);
  if (
    !present(marker) ||
    !lstatSync(marker).isFile() ||
    lstatSync(marker).isSymbolicLink() ||
    lstatSync(marker).nlink !== 1
  ) {
    throw new Error(`OpenCode skill collision: ${destination} is not marked as WIQD-owned.`);
  }
  let recorded;
  try {
    if (lstatSync(marker).size > 1024 * 1024) throw new Error('Oversized marker');
    recorded = JSON.parse(readFileSync(marker, 'utf8'));
  } catch {
    throw new Error(`OpenCode skill ownership marker is unreadable: ${marker}`);
  }
  const current = snapshot(destination);
  if (
    recorded?.schemaVersion !== schemaVersion ||
    recorded.source !== source ||
    !/^[a-f0-9]{64}$/.test(recorded.archiveSha256 ?? '') ||
    !isDeepStrictEqual(current.files, recorded.files) ||
    !isDeepStrictEqual(current.directories, recorded.directories)
  ) {
    throw new Error(
      `OpenCode skill has an invalid ownership marker or user changes: ${destination}. Preserve it and resolve the collision before retrying.`,
    );
  }
  validateSkill(destination);
  return recorded;
}

export class OpenCodeSkillSetupError extends Error {
  constructor(code, message, recoveryDirectory) {
    super(message);
    this.name = 'OpenCodeSkillSetupError';
    this.code = code;
    this.recoveryDirectory = recoveryDirectory;
  }
}

export function parseOpenCodeConfigOutput(output) {
  const configDirectory = output.replace(/\r?\n$/, '');
  skillDestination(configDirectory);
  return configDirectory;
}

async function downloadArchive(signal) {
  const response = await globalThis.fetch(source, { signal, redirect: 'error' });
  if (!response.ok) throw new Error(`Public WIQD skill download failed (HTTP ${response.status}).`);
  const chunks = [];
  let size = 0;
  for await (const chunk of response.body) {
    size += chunk.length;
    if (size > maxBytes) {
      throw new Error('Public WIQD skill archive exceeds the download limit.');
    }
    chunks.push(chunk);
  }
  return Buffer.concat(chunks);
}

async function terminateArchiveTree(child) {
  if (!child.pid) return true;
  if (process.platform === 'win32') {
    return new Promise((resolveTerminated) => {
      execFile(
        process.env.SystemRoot
          ? join(process.env.SystemRoot, 'System32', 'taskkill.exe')
          : 'taskkill',
        ['/T', '/F', '/PID', String(child.pid)],
        { windowsHide: true, timeout: 5000 },
        (error) => resolveTerminated(!error),
      );
    });
  }
  try {
    process.kill(-child.pid, 'SIGKILL');
  } catch (error) {
    if (error.code === 'ESRCH') return true;
    return false;
  }
  const deadline = Date.now() + 5000;
  while (true) {
    try {
      process.kill(-child.pid, 0);
    } catch (error) {
      if (error.code === 'ESRCH') return true;
      return false;
    }
    if (Date.now() >= deadline) return false;
    await new Promise((resolvePoll) => setTimeout(resolvePoll, 25));
  }
}

async function runTar(tarPath, args, signal, cwd) {
  signal?.throwIfAborted();
  return new Promise((resolveResult, reject) => {
    const child = spawn(tarPath, args, {
      cwd,
      windowsHide: true,
      stdio: ['ignore', 'pipe', 'pipe'],
      detached: process.platform !== 'win32',
    });
    let stdout = '';
    let stderr = '';
    let failure;
    let termination;
    let finished = false;
    const rejectCleanup = () => {
      if (finished) return;
      finished = true;
      signal?.removeEventListener('abort', abort);
      reject(
        new OpenCodeSkillSetupError(
          'NATIVE_CLEANUP_FAILED',
          'Owned archive-process cleanup could not be confirmed.',
        ),
      );
    };
    const stop = (error) => {
      failure ??= error;
      termination ??= terminateArchiveTree(child).then((terminated) => {
        if (!terminated) rejectCleanup();
      }, rejectCleanup);
    };
    const abort = () => stop(signal.reason);
    signal?.addEventListener('abort', abort, { once: true });
    child.on('error', (error) => {
      failure = error;
    });
    child.stdout.setEncoding('utf8').on('data', (text) => {
      if (failure || finished) return;
      stdout += text;
      if (stdout.length > 4 * 1024 * 1024) {
        stop(new Error('Public WIQD archive listing exceeds the supported limit.'));
      }
    });
    child.stderr.setEncoding('utf8').on('data', (text) => {
      stderr = (stderr + text).slice(-4096);
    });
    child.on('close', async (code) => {
      await termination;
      if (finished) return;
      finished = true;
      signal?.removeEventListener('abort', abort);
      if (failure) reject(failure);
      else if (code !== 0)
        reject(new Error(`Public WIQD skill extraction failed: ${stderr.trim()}`));
      else resolveResult(stdout);
    });
  });
}

function validateSkill(root) {
  const text = new TextDecoder('utf-8', { fatal: true })
    .decode(readFileSync(join(root, 'SKILL.md')))
    .replaceAll('\r\n', '\n');
  const frontmatter = text.match(/^---\n([\s\S]*?)\n---\n/);
  const description = frontmatter?.[1].match(/^description:[ \t]*(.+)$/m)?.[1].trim();
  if (
    !frontmatter ||
    !/^name:\s*(?:wiqd|"wiqd"|'wiqd')\s*$/m.test(frontmatter[1]) ||
    !description ||
    /^(?:"\s*"|'\s*'|[>|][-+]?)$/.test(description) ||
    !text.slice(frontmatter[0].length).trim()
  ) {
    throw new Error(
      'The published WIQD orchestrator has invalid or missing skill frontmatter/body.',
    );
  }
}

function skillDestination(configDirectory) {
  if (
    typeof configDirectory !== 'string' ||
    !isAbsolute(configDirectory) ||
    // Root-relative Windows paths would inherit WIQD's current drive.
    (process.platform === 'win32' &&
      !/^(?:[a-z]:[\\/]|[\\/]{2}[^\\/]+[\\/][^\\/]+(?:[\\/]|$))/i.test(configDirectory)) ||
    // eslint-disable-next-line no-control-regex -- reason: Control bytes cannot be safe path content.
    /[\x00-\x1f\x7f]/.test(configDirectory)
  ) {
    throw new Error(
      'OpenCode setup requires exactly one absolute config path from "opencode debug paths config".',
    );
  }
  const skills = join(resolve(configDirectory), 'skills');
  assertDirectoryChain(skills);
  return join(skills, 'wiqd');
}

export function inspectOpenCodeSkill(configDirectory) {
  const destination = skillDestination(configDirectory);
  const recorded = inspectOwnedSkill(destination);
  return recorded ? { destination, archiveSha256: recorded.archiveSha256 } : null;
}

export async function installOpenCodeSkill({
  configDirectory,
  tarPath,
  signal,
  fetchArchive = downloadArchive,
  runArchiveCommand = runTar,
  refreshExisting = true,
}) {
  const destination = skillDestination(configDirectory);
  if (
    tarPath !== undefined &&
    (typeof tarPath !== 'string' || !isAbsolute(tarPath) || !existsSync(tarPath))
  ) {
    throw new Error('OpenCode setup requires an existing tar executable at an absolute path.');
  }
  signal?.throwIfAborted();
  const skills = dirname(destination);
  assertDirectoryChain(skills);
  mkdirSync(skills, { recursive: true });
  assertDirectoryChain(skills);
  const lock = join(skills, '.wiqd-opencode.lock');
  let lockHandle;
  try {
    lockHandle = openSync(lock, 'wx', 0o600);
  } catch (error) {
    if (error.code !== 'EEXIST') throw error;
    throw new Error(
      `OpenCode WIQD setup is locked: ${lock}. Let the other installer finish; inspect an interrupted attempt before removing its lock.`,
      { cause: error },
    );
  }
  let work;
  let retainRecovery = false;
  let retainLock = false;
  const lockIdentity = fstatSync(lockHandle);
  const ownsLock = () => {
    if (!present(lock)) return false;
    const current = lstatSync(lock);
    return current.isFile() && current.dev === lockIdentity.dev && current.ino === lockIdentity.ino;
  };
  const renameOwnedSkill = (from, to, expected) => {
    // Keep retries synchronous for rollback safety; Windows readers can briefly
    // deny renaming a freshly copied tree.
    for (const wait of [0, 10, 20, 40, 80, 160]) {
      if (wait) Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, wait);
      assertDirectoryChain(skills);
      if (!ownsLock())
        throw new Error('The OpenCode setup lock changed during installation; setup stopped.');
      if (present(to) || !isDeepStrictEqual(expected, inspectOwnedSkill(from))) {
        throw new Error('The OpenCode WIQD skill changed during setup; retry after inspecting it.');
      }
      try {
        renameSync(from, to);
        return;
      } catch (error) {
        if (
          process.platform !== 'win32' ||
          !['EPERM', 'EBUSY', 'EACCES'].includes(error.code) ||
          wait === 160
        ) {
          throw error;
        }
      }
    }
  };
  try {
    const previous = inspectOwnedSkill(destination);
    if (previous && !refreshExisting) {
      return { destination, archiveSha256: previous.archiveSha256, changed: false };
    }
    if (!tarPath) {
      throw new Error('OpenCode setup requires an existing tar executable at an absolute path.');
    }
    const archive = await fetchArchive(signal);
    signal?.throwIfAborted();
    if (!Buffer.isBuffer(archive) || archive.length === 0 || archive.length > maxBytes) {
      throw new Error('Public WIQD skill archive is empty or exceeds the download limit.');
    }
    try {
      gunzipSync(archive, { maxOutputLength: maxBytes });
    } catch (error) {
      throw new Error(
        `Public WIQD archive is invalid or exceeds the 64 MiB unpacked limit: ${error.message}`,
        { cause: error },
      );
    }
    work = mkdtempSync(join(skills, '.wiqd-opencode-'));
    const archivePath = join(work, 'public.tgz');
    writeFileSync(archivePath, archive, { flag: 'wx', mode: 0o600 });
    // Relative archive arguments also work with MSYS tar, which otherwise
    // interprets a Windows drive letter as a remote archive host.
    const entries = (await runArchiveCommand(tarPath, ['-tzf', 'public.tgz', member], signal, work))
      .replace(/[\r\n]+$/, '')
      .split(/\r?\n/);
    const seen = new Set();
    for (const entry of entries) {
      const name = entry.replace(/\/$/, '');
      if (
        (name !== member && !name.startsWith(`${member}/`)) ||
        // eslint-disable-next-line no-control-regex -- reason: Archive paths must reject control bytes.
        /[\\\x00-\x1f\x7f]/.test(name) ||
        name
          .split('/')
          .some(
            (part) =>
              part === '.' ||
              part === '..' ||
              !part ||
              /[:*?"<>|]|[. ]$/.test(part) ||
              /^(?:con|prn|aux|nul|com[0-9]|lpt[0-9])(?:\.|$)/i.test(part),
          ) ||
        seen.has(name.toLowerCase())
      ) {
        throw new Error('Public WIQD archive contains an unsafe or duplicate skill path.');
      }
      seen.add(name.toLowerCase());
    }
    if (entries.length > 3000 || !entries.includes(`${member}/SKILL.md`)) {
      throw new Error('Public WIQD archive is oversized or does not contain the WIQD skill.');
    }
    const types = (await runArchiveCommand(tarPath, ['-tvzf', 'public.tgz', member], signal, work))
      .replace(/[\r\n]+$/, '')
      .split(/\r?\n/);
    if (types.length !== entries.length || types.some((line) => !/^[-d]/.test(line))) {
      throw new Error('Public WIQD archive contains a link or unsupported skill entry.');
    }
    const unpack = join(work, 'unpack');
    mkdirSync(unpack);
    await runArchiveCommand(tarPath, ['-xzf', 'public.tgz', '-C', 'unpack', member], signal, work);
    const incoming = join(unpack, ...member.split('/'));
    if (present(join(incoming, markerName))) {
      throw new Error('The public skill contains a reserved WIQD installer marker.');
    }
    validateSkill(incoming);
    const contents = snapshot(incoming);
    const staged = join(work, 'skill');
    mkdirSync(staged);
    for (const directory of contents.directories) mkdirSync(join(staged, directory));
    for (const file of Object.keys(contents.files)) {
      copyFileSync(join(incoming, file), join(staged, file), constants.COPYFILE_EXCL);
    }
    const ownership = { schemaVersion, source, archiveSha256: digest(archive), ...contents };
    writeFileSync(join(staged, markerName), `${JSON.stringify(ownership, null, 2)}\n`, {
      flag: 'wx',
      mode: 0o600,
    });
    inspectOwnedSkill(staged);
    signal?.throwIfAborted();
    assertDirectoryChain(skills);
    if (!ownsLock())
      throw new Error('The OpenCode setup lock changed during installation; setup stopped.');
    if (!isDeepStrictEqual(previous, inspectOwnedSkill(destination))) {
      throw new Error('The OpenCode WIQD skill changed during setup; retry after inspecting it.');
    }
    const backup = join(work, 'previous');
    // Keep the rename/restore boundary synchronous so cancellation cannot strand
    // the previous skill between these two filesystem operations.
    if (previous) renameOwnedSkill(destination, backup, previous);
    try {
      renameOwnedSkill(staged, destination, ownership);
    } catch (error) {
      if (previous) {
        try {
          renameOwnedSkill(backup, destination, previous);
        } catch {
          retainRecovery = true;
          throw new OpenCodeSkillSetupError(
            'SKILL_RECOVERY_REQUIRED',
            `OpenCode skill replacement failed; the prior skill is retained at ${backup}.`,
            relative(resolve(configDirectory), backup),
          );
        }
      }
      throw error;
    }
    try {
      inspectOwnedSkill(destination);
    } catch (error) {
      retainRecovery = Boolean(previous);
      throw new OpenCodeSkillSetupError(
        'SKILL_RECOVERY_REQUIRED',
        `OpenCode skill deployment could not be verified at ${destination}.${previous ? ` The prior skill is retained at ${backup}.` : ''} ${error.message}`,
        relative(resolve(configDirectory), previous ? backup : destination),
      );
    }
    return { destination, archiveSha256: ownership.archiveSha256, changed: true };
  } catch (error) {
    if (
      error instanceof OpenCodeSkillSetupError &&
      error.code === 'NATIVE_CLEANUP_FAILED' &&
      work
    ) {
      retainRecovery = true;
      retainLock = true;
      error.recoveryDirectory = relative(resolve(configDirectory), work);
    }
    throw error;
  } finally {
    try {
      if (work && !retainRecovery) rmSync(work, { recursive: true, force: true });
    } finally {
      closeSync(lockHandle);
      if (ownsLock()) {
        if (!retainLock) rmSync(lock);
      } else {
        // eslint-disable-next-line no-unsafe-finally -- reason: Lost lock ownership must override every result.
        throw new Error(`OpenCode setup lock changed; unfamiliar state was preserved at ${lock}.`);
      }
    }
  }
}

export async function runStandaloneOpenCodeSetup() {
  const controller = new globalThis.AbortController();
  let cancelled = false;
  const cancel = () => {
    cancelled = true;
    controller.abort(new Error('OpenCode WIQD skill setup cancelled.'));
  };
  process.on('SIGINT', cancel);
  process.on('SIGTERM', cancel);
  // Installer children have no shared console on Windows. EOF supplies the same
  // cooperative stop without exposing a public host command or deleting its lock.
  process.stdin.on('end', cancel);
  process.stdin.resume();
  const timeout = setTimeout(
    () => controller.abort(new Error('OpenCode WIQD skill setup timed out.')),
    120_000,
  );
  try {
    const [mode, configurationOutputPath, tarPath] = process.argv.slice(2);
    if (mode !== '--config-output' || !configurationOutputPath || !tarPath) {
      throw new Error('OpenCode skill setup requires its owned discovery output and extractor.');
    }
    const configDirectory = parseOpenCodeConfigOutput(
      new TextDecoder('utf-8', { fatal: true }).decode(readFileSync(configurationOutputPath)),
    );
    const result = await installOpenCodeSkill({
      configDirectory,
      tarPath,
      signal: controller.signal,
    });
    console.log(
      `WIQD public skill installed (opencode): ${result.destination}. Start a new OpenCode session and use @wiqd. This does not establish workflow readiness.`,
    );
  } catch (error) {
    console.error(`OpenCode WIQD skill setup failed: ${error.message}`);
    process.exitCode = cancelled ? 130 : 1;
  } finally {
    clearTimeout(timeout);
    process.removeListener('SIGINT', cancel);
    process.removeListener('SIGTERM', cancel);
    process.stdin.removeListener('end', cancel);
    process.stdin.pause();
  }
}
// opencode-runtime:end
await runStandaloneOpenCodeSetup();
'@
        $temporary = [IO.Path]::GetTempFileName()
        $configurationOutputPath = $null
        $runtimePath = "$temporary.mjs"
        $ownsRuntime = $false
        try {
            $configurationOutputPath = [IO.Path]::GetTempFileName()
            [IO.File]::Move($temporary, $runtimePath)
            $ownsRuntime = $true
            [IO.File]::WriteAllText($runtimePath, $runtime, [Text.UTF8Encoding]::new($false))
            [IO.File]::WriteAllText($configurationOutputPath, $probe.StdOut, [Text.UTF8Encoding]::new($false))
            $result = Invoke-WiqdPluginHost -Cli 'OpenCode WIQD skill acquisition' -Arguments @($runtimePath, '--config-output', $configurationOutputPath, $tar.Source) -ExecutablePath $script:NodeExe -TimeoutMs 150000 -CooperativeStop
            return [pscustomobject]@{
                ExitCode = $result.ExitCode
                Failed = $result.ExitCode -ne 0
                Combined = @($probe.StdErr, $result.StdErr, $result.StdOut)
            }
        } finally {
            if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary) }
            if ([IO.File]::Exists($configurationOutputPath)) { [IO.File]::Delete($configurationOutputPath) }
            if ($ownsRuntime -and [IO.File]::Exists($runtimePath)) { [IO.File]::Delete($runtimePath) }
        }
    } catch {
        return [pscustomobject]@{ ExitCode = 1; Failed = $true; Combined = @("OpenCode WIQD skill setup failed: $($_.Exception.Message)") }
    }
}
# opencode-skills:end


function Get-SafeRegistryLabel {
    param([string]$Registry)

    if ([string]::IsNullOrWhiteSpace($Registry)) { return "configured npm registry" }
    try {
        $uri = [uri]$Registry
        if (-not $uri.IsAbsoluteUri -or $uri.Scheme -notin @('http', 'https') -or -not $uri.Host) {
            return "configured npm registry"
        }
        $port = if ($uri.IsDefaultPort) { "" } else { ":$($uri.Port)" }
        return "$($uri.Scheme)://$($uri.IdnHost)$port"
    } catch {
        return "configured npm registry"
    }
}

function Protect-NpmDiagnostic {
    param([string]$Text)

    if ([string]::IsNullOrEmpty($Text)) { return $Text }
    $safe = $Text -replace '(?i)(https?://)[^/@\s]+@', '$1'
    $safe = $safe -replace '(?i)([?&](?:access_token|token|auth|password|passwd|apikey|api_key)=)[^&\s]+', '$1[REDACTED]'
    $safe = $safe -replace "$([char]27)\[[0-9;?]*[ -/]*[@-~]", ''
    $safe = $safe -replace '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]', ''
    if ($safe.Length -gt 8192) { return $safe.Substring($safe.Length - 8192) }
    return $safe
}

function Protect-InstallerDiagnostic {
    param([string]$Text)

    if ([string]::IsNullOrEmpty($Text)) { return $Text }
    $safe = $Text -replace '(?i)(https?://)[^/@\s]+@', '$1'
    $safe = $safe -replace '(?i)([?&](?:access_token|token|auth|password|passwd|apikey|api_key)=)[^&\s]+', '$1[REDACTED]'
    $safe = $safe -replace "$([char]27)\[[0-9;?]*[ -/]*[@-~]", ''
    $safe = $safe -replace '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]', ''
    $safe = $safe -replace '(?i)\b(Authorization\s*[:=]\s*(?:Bearer|Basic)\s+)\S+', '$1<REDACTED>'
    $safe = $safe -replace '(?i)\b(access[_-]?token|token|auth|password|passwd|secret|apikey|api_key)\s*[:=]\s*(?:"[^"]*"|''[^'']*''|[^\s,;]+)', '$1=<REDACTED>'
    $safe = $safe -replace '(?i)\bhttps?://[^\s<>"'']+', '<URL>'
    $safe = $safe -replace '\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b', '[EMAIL]'
    $safe = $safe -replace '\b[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}\b', '[GUID]'
    $safe = $safe -replace '(?i)\b[A-Z]:\\(?:[^\\<>:"|?*\r\n\s]+\\?)+', '<PATH>'
    $safe = $safe -replace '(?<![:/\w])/(?:home|Users|root|var|tmp|etc)/[^\s:;"]+', '<PATH>'
    if ($safe.Length -gt 4096) { return "…" + $safe.Substring($safe.Length - 4095) }
    return $safe
}

function ConvertTo-SafePowerShellLiteral {
    param([string]$Value)

    # CR/LF is literal inside single quotes, but printing it would forge extra
    # recovery-log lines. Returning no command avoids changing the target path.
    if ($Value -match "[`r`n]") { return $null }

    $safe = $Value -replace "$([char]27)\][^$([char]7)]*(?:$([char]7)|$([char]27)\\)", ''
    $safe = $safe -replace "$([char]27)\[[0-9;?]*[ -/]*[@-~]", ''
    $safe = $safe -replace '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]', ''
    # PowerShell also treats smart single quotes as literal delimiters.
    return "'" + ($safe -replace "(['\u2018\u2019\u201A\u201B])", '$1$1') + "'"
}

# Runs a `wiqd --version` / `wiqd doctor` install-time smoke-test through
# Invoke-Native with WIQD_INSTALLER_PROBE=1 and WIQD_TELEMETRY=0 scoped to
# just this call. Install machinery is not real user activity: it must not
# emit a telemetry event, and it must not consume the CLI's one-time
# first-run disclosure before the user's first genuine invocation.
# Prior env values are restored immediately after,
# so the setting never leaks to the rest of the script or the user's session.
function Invoke-WiqdProbe {
    param([Parameter(Mandatory)][scriptblock]$Command)

    $prevProbe = $env:WIQD_INSTALLER_PROBE
    $prevTelemetry = $env:WIQD_TELEMETRY
    $env:WIQD_INSTALLER_PROBE = '1'
    $env:WIQD_TELEMETRY = '0'
    try {
        return Invoke-Native $Command
    } finally {
        $env:WIQD_INSTALLER_PROBE = $prevProbe
        $env:WIQD_TELEMETRY = $prevTelemetry
    }
}

# R32: npm's "already installed" decision is metadata-only — it compares the
# registered package.json version and never checksums the extracted tree, so an
# interrupted install can leave @microsoft/wiqd registered-but-incomplete
# (package.json present, bundle missing) while the version-skip gate still fires.
# This checks the two artifacts that MUST exist and be non-empty for the CLI to
# run: the bin launcher and the esbuild bundle. Transitive deps, the .ps1 shim,
# seeded config, and package.json are deliberately excluded (pruned deps and
# optional files produce false positives; package.json is what npm already
# trusts). Returns the list of missing-or-empty artifact paths; an empty list
# means the install is complete. Fails closed (reports incomplete) when the npm
# global root can't be resolved rather than passing blind.
function Test-WiqdInstallComplete {
    $missing = [System.Collections.Generic.List[string]]::new()

    if (-not $script:NpmExe) {
        $missing.Add('npm (could not resolve npm global root)')
        return $missing.ToArray()
    }

    $rootResult = Invoke-Native { & $script:NpmExe root -g --loglevel=error }
    $npmRoot = if ($rootResult -and -not $rootResult.Failed) {
        ($rootResult.StdOut -join "`n").Trim()
    } else {
        $null
    }
    if (-not $npmRoot) {
        $missing.Add('npm (could not resolve npm global root)')
        return $missing.ToArray()
    }

    $requiredArtifacts = @(
        (Join-Path $npmRoot (Join-Path $WiqdPackage 'bin/wiqd.js')),
        (Join-Path $npmRoot (Join-Path $WiqdPackage 'dist/wiqd-cli.cjs'))
    )

    foreach ($artifact in $requiredArtifacts) {
        $item = Get-Item -LiteralPath $artifact -ErrorAction SilentlyContinue
        if (-not $item -or $item.Length -le 0) {
            $missing.Add($artifact)
        }
    }

    return $missing.ToArray()
}

function Confirm-WiqdInstallComplete {
    $missingArtifacts = @(Test-WiqdInstallComplete)
    if ($missingArtifacts.Count -eq 0) { return $true }
    Write-Err "installation incomplete. Repair:"
    Write-Hint "  npm uninstall -g $WiqdPackage, then re-run this installer."
    return $false
}

function Write-WiqdLauncherRepair {
    Write-Err "wiqd is installed, but the npm-owned launcher could not run."
    Write-Hint "wiqd installed, but not yet on PATH. Restart your terminal."
    Write-Hint "Ensure Node.js and the selected npm prefix are on PATH, then retry."
    Write-Hint "Still failing? npm uninstall -g $WiqdPackage, then re-run this installer."
}

# Deprecated npm config keys (npm 10.x).
$script:DeprecatedNpmConfigKeys = @(
    'always-auth',
    'cache-min', 'cache-max',
    'cache-lock-stale', 'cache-lock-wait', 'cache-lock-retries',
    'production', 'optional', 'dev'
)

# Reads ~/.npmrc directly (NOT `npm config list` — that command itself
# emits the deprecation warnings we're trying to surface, re-triggering
# the very stderr-noise class we're protecting users from). Returns the
# array of deprecated keys present, or @() if none. Idempotent / cached.
function Test-NpmConfigDeprecation {
    if ($script:NpmConfigDeprecationChecked) {
        return $script:NpmConfigDeprecationFound
    }

    $found = @()
    try {
        $npmrcPath = Join-Path $env:USERPROFILE '.npmrc'
        if (Test-Path -LiteralPath $npmrcPath) {
            $lines = Get-Content -LiteralPath $npmrcPath -ErrorAction SilentlyContinue
            foreach ($raw in $lines) {
                $line = $raw.Trim()
                if (-not $line -or $line.StartsWith('#') -or $line.StartsWith(';')) { continue }
                $eq = $line.IndexOf('=')
                if ($eq -lt 1) { continue }
                $key = $line.Substring(0, $eq).Trim()
                if ($script:DeprecatedNpmConfigKeys -contains $key -and $found -notcontains $key) {
                    $found += $key
                }
            }
        }
    } catch {
        # Best-effort: missing or unreadable npmrc must not block installation.
    }

    $script:NpmConfigDeprecationFound = $found
    $script:NpmConfigDeprecationChecked = $true
    return $found
}

# Emits the yellow warning for deprecated npmrc keys (call site decides
# WHEN to surface — typically once at the top of the wiqd-install step).
function Show-NpmConfigDeprecationWarning {
    $found = Test-NpmConfigDeprecation
    if ($found.Count -eq 0) { return }

    Write-Host ""
    Write-Warn "Deprecated npm config keys detected in ~/.npmrc:"
    foreach ($key in $found) {
        Write-Host "     $key" -ForegroundColor DarkYellow
    }
    Write-Hint "  These trigger npm warnings that may clutter installer output."
    Write-Hint "  Cleanup (run for each key above): npm config delete <key>"
    Write-Host ""
}

# Returns $true when the installer is allowed to prompt the user
# interactively. Falls closed: any exception → not interactive. CI
# environments, redirected stdin, $env:WIQD_INSTALLER_NON_INTERACTIVE,
# and the -NonInteractive flag (via $script:ForceNonInteractive) all
# suppress the prompt. Public island: both 1P and 3P installers gate
# their EULA prompt on this function, so it must survive the mirror strip.
function Test-IsInstallerInteractive {
    if ($script:ForceNonInteractive) { return $false }
    if ($env:CI) { return $false }
    if ($env:WIQD_INSTALLER_NON_INTERACTIVE) { return $false }
    try {
        return -not [Console]::IsInputRedirected
    } catch {
        return $false
    }
}

function Install-NpmGlobalPackages {
    # The ONE `npm install -g` primitive for every install source: every
    # registry-name or local-tarball install funnels through here with an
    # ORDERED spec list. When two specs are given, order matters — pass the
    # host tarball/name FIRST and any dependent tarball SECOND so the
    # dependent's exact host-version pin resolves from the co-installed local
    # tarball instead of the (not-yet-published) registry.
    param(
        [Parameter(Mandatory)][string[]]$Packages,
        [string]$DisplayName = "wiqd",
        [string]$Registry,
        [string]$RegistryScope,
        [switch]$SuppressFailureDiagnostics
    )

    Write-Info "Installing $DisplayName..."

    if (-not $script:NpmExe) {
        Write-Warn "npm not found on PATH"
        return $false
    }

    # Single plain global install. The published @microsoft/wiqd tarball no
    # longer declares bundledDependencies (its bundled extension stubs ship as
    # plain files under extensions/), so npm 11 reifies the full transitive tree on
    # the first pass and runs every install/postinstall script — including
    # @azure/msal-node-runtime's copyBinaries.js, which stages the MSAL native
    # binding. No --ignore-scripts, no in-dir backfill, no npm rebuild —
    # a single-pass npm install.
    # Shared registry arguments are empty for normal installer flows. The
    # explicit parameters remain available for callers that deliberately need
    # to target a registry.
    $resolvedPackages = @(
        foreach ($packageSpec in $Packages) {
            if ($packageSpec -match '\.tgz$' -and (Test-Path -LiteralPath $packageSpec)) {
                (Resolve-Path -LiteralPath $packageSpec).Path
            } else {
                $packageSpec
            }
        }
    )
    $npmArgs = @("install", "-g") + $resolvedPackages + @($script:NpmRegistryArgs) + @("--loglevel=error")
    if ($Registry) {
        $npmArgs += @("--registry", $Registry)
        # A scoped package resolves through its `@scope:registry` config, which
        # takes precedence over the generic --registry flag. Pin the scope too,
        # otherwise the attempt silently resolves against the user's scoped
        # registry while we report (and record) the one we passed to --registry.
        if ($RegistryScope) {
            $npmArgs += @("--${RegistryScope}:registry=$Registry")
        }
    }

    $script:LastNpmErrorCode = $null
    $script:LastNpmRegistry = $Registry
    $script:LastNpmMissingSpec = $null
    $npmWorkingDirectory = Join-Path ([System.IO.Path]::GetTempPath()) ("wiqd-npm-" + [Guid]::NewGuid().ToString("N"))
    $locationPushed = $false
    try {
        New-Item -ItemType Directory -Path $npmWorkingDirectory -Force | Out-Null
        Push-Location -LiteralPath $npmWorkingDirectory
        $locationPushed = $true
        $r = Invoke-Native { & $script:NpmExe @npmArgs }
    } finally {
        if ($locationPushed) { Pop-Location }
        Remove-Item -LiteralPath $npmWorkingDirectory -Recurse -Force -ErrorAction SilentlyContinue
    }
    $npmOutput = $r.StdOut

    if ($r.ExitCode -ne 0) {
        # Capture the npm error code (e.g. E404) before any classification so the
        # auto-mode caller can offer an actionable registry-retry / recovery hint.
        $npmError = $r.StdErr -join "`n"
        if ($npmError -match '(?i)\bnpm\s+(?:error|ERR!)\s+code\s+(E[A-Z0-9]+)\b') {
            $script:LastNpmErrorCode = $Matches[1].ToUpperInvariant()
        }
        # npm has used both legacy and current wording for the unresolved spec.
        # Capture either form so dependency failures are not blamed on the root.
        if ($npmError -match "(?i)(?:404\s+)?(?:The requested resource\s+)?'([^']+)'(?:\s+is\s+not\s+in\s+this\s+registry|\s+could\s+not\s+be\s+found)") {
            $script:LastNpmMissingSpec = $Matches[1].Trim()
        }
        # Classify an EEXIST file conflict distinctly from a network/registry
        # failure (R35). npm aborts the whole global install with EEXIST when a
        # launcher target already exists but isn't owned by the installing
        # package — a purely LOCAL problem the GitHub fallback can't fix (it
        # would hit the identical conflict). Name the exact conflicting file and
        # the removal command, raise the conflict flag so the auto-mode caller
        # skips the misleading network fallback, and stop. Delete nothing.
        $combined = ($r.Combined -join "`n")
        if ($combined -match 'EEXIST') {
            $script:NpmInstallConflict = $true
            $conflictPath = if ($combined -match '(?im)^\s*npm error path\s+(.+?)\s*$') { $Matches[1].Trim() } else { $null }
            Write-Err "npm install failed: a file already exists (EEXIST)."
            if ($conflictPath) {
                Write-Hint "Remove-Item '$conflictPath' -Force   (then re-run this installer)"
            }
            return $false
        }
        # Classify an EACCES/EPERM permission failure distinctly from a
        # network/registry failure (R35). npm aborts the global install when it
        # can't write to the global prefix — a purely LOCAL problem the
        # GitHub fallback can't fix. Lead with the npm-recommended remedy
        # (point npm at a user-writable prefix), offer elevation as the
        # alternative, and stop. Change nothing. npm itself discourages
        # `sudo npm install -g`, so re-running as Administrator is the fallback,
        # not the headline.
        $hasPermissionCode = $combined -match '(?im)^\s*npm\s+(?:error|ERR!)\s+code\s+(?:EACCES|EPERM)\s*$'
        $hasFilesystemPath = $combined -match '(?im)^\s*npm\s+(?:error|ERR!)\s+path\s+.+$'
        if ($hasPermissionCode -and $hasFilesystemPath) {
            $script:NpmInstallPermission = $true
            $prefixResult = Invoke-Native { & $script:NpmExe config get prefix --loglevel=error }
            $npmPrefix = if ($prefixResult.StdOut.Count -gt 0) { $prefixResult.StdOut[0].Trim() } else { $null }
            Write-Err "npm install failed: permission denied on the npm global prefix (EACCES/EPERM)."
            Write-Hint "Point npm at a user-writable prefix, or re-run this installer as Administrator:"
            if ($npmPrefix) {
                Write-Hint "  (current global prefix: $npmPrefix)"
            }
            Write-Hint "  npm config set prefix <dir>   (then re-run this installer)"
            return $false
        }
        if ($SuppressFailureDiagnostics) {
            return $false
        }

        Write-Warn "npm install failed for $DisplayName"

        # A hidden DevUI server (this bug's historical root cause) can hold an
        # OS-level lock on files under its own install directory, which then
        # surfaces here as an opaque npm `EBUSY`/"resource busy or locked"
        # dump instead of a clear cause. Detect that specific shape and ADD
        # the fix to the raw npm error rather than replacing it: an EBUSY
        # anywhere else under the wiqd install (an editor, antivirus, a
        # running LSP) is a different problem, and swallowing npm's own output
        # would make it strictly harder to diagnose than before.
        $combinedOutput = ($r.Combined + $r.StdErr) -join "`n"
        $isDevUiLock = ($combinedOutput -match '(?i)EBUSY|resource busy or locked') -and
            ($combinedOutput -match '(?i)wiqd-ext-devui')

        if ($isDevUiLock) {
            Write-Hint "A running Work IQ DevUI process is using these files, so the install could not replace them."
            Write-Hint "Stop it first — press Ctrl+C in its console window, or run:  wiqd devui stop"
            Write-Hint "If neither works (a server started before this fix has no window and no stop support),"
            Write-Hint "end the 'node' process listening on port 7317 via Task Manager, or reboot."
            Write-Hint "Then re-run this install."
        }
        if ($r.StdErr.Count -gt 0) {
            Write-Hint (Protect-NpmDiagnostic ($r.StdErr -join ' '))
        }
        # Only the trusted public constant is safe to embed in a copyable command.
        $isPublicRegistry = $Registry -and $Registry.TrimEnd('/') -eq $script:PublicNpmRegistry.TrimEnd('/')
        $registryHint = if ($isPublicRegistry) { " --registry $script:PublicNpmRegistry" } else { "" }
        Write-Hint "Re-run 'npm install -g $($Packages -join ' ')$registryHint' to see the full npm error output."
        return $false
    }

    $successLine = $npmOutput |
        ForEach-Object { $_.ToString().Trim() } |
        Where-Object { $_ -match "added|changed|up to date" } |
        Select-Object -First 1

    if ($successLine) {
        Write-Ok $successLine
    } else {
        Write-Ok "$DisplayName installed successfully"
    }

    return $true
}

function Get-WiqdInstalledLauncher {
    if (-not $script:NpmExe) { return $null }
    $prefixResult = Invoke-Native { & $script:NpmExe prefix -g --loglevel=error }
    if ($prefixResult.Failed -or $prefixResult.StdOut.Count -eq 0) { return $null }
    $prefix = $prefixResult.StdOut[0].Trim()
    if ([string]::IsNullOrWhiteSpace($prefix)) { return $null }
    $candidate = if ($IsWindows -or $env:OS -eq 'Windows_NT') {
        Join-Path $prefix 'wiqd.cmd'
    } else {
        Join-Path $prefix 'bin/wiqd'
    }
    if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    return $null
}

function Show-WiqdLauncherPathWarning {
    $resolved = Get-Command wiqd -ErrorAction SilentlyContinue
    $comparison = if ($IsWindows -or $env:OS -eq 'Windows_NT') { [StringComparison]::OrdinalIgnoreCase } else { [StringComparison]::Ordinal }
    if ($resolved -and $resolved.CommandType -in @('Application', 'ExternalScript') -and
        [string]::Equals($resolved.Source, $script:WiqdLauncher, $comparison)) { return }

    if ($resolved) {
        $current = if ($resolved.Source) { $resolved.Source } else { "$($resolved.CommandType): $($resolved.Name)" }
        Write-Warn "The normal wiqd command resolves elsewhere: $current"
    } else {
        Write-Warn "The normal wiqd command is not available in this shell."
    }
    Write-Hint "Verified npm launcher: $script:WiqdLauncher"
    Write-Hint "Compare 'Get-Command wiqd -All' with 'npm prefix -g'. Reorder PATH or manually remove the stale launcher, then restart your terminal."
    Write-Hint "No launchers outside the selected npm prefix were changed."
}

function Invoke-WiqdInstalled {
    param([Parameter(Mandatory)][string[]]$Arguments)
    if (-not $script:WiqdLauncher) { $script:WiqdLauncher = Get-WiqdInstalledLauncher }
    if (-not $script:WiqdLauncher) {
        return [pscustomobject]@{
            StdOut = @(); StdErr = @('The npm-owned wiqd launcher was not found at the selected global prefix.')
            Combined = @('The npm-owned wiqd launcher was not found at the selected global prefix.')
            ExitCode = 2; Failed = $true
        }
    }
    $priorProbe = $env:WIQD_INSTALLER_PROBE
    $priorTelemetry = $env:WIQD_TELEMETRY
    try {
        $env:WIQD_INSTALLER_PROBE = '1'
        $env:WIQD_TELEMETRY = '0'
        return Invoke-Native { & $script:WiqdLauncher @Arguments }
    } finally {
        if ($null -eq $priorProbe) { Remove-Item Env:\WIQD_INSTALLER_PROBE -ErrorAction SilentlyContinue } else { $env:WIQD_INSTALLER_PROBE = $priorProbe }
        if ($null -eq $priorTelemetry) { Remove-Item Env:\WIQD_TELEMETRY -ErrorAction SilentlyContinue } else { $env:WIQD_TELEMETRY = $priorTelemetry }
    }
}

function Invoke-WiqdSeedDefaults {
    # Seed the default extension registrations at install time via the host's own
    # hidden `wiqd ext seed-defaults` command. Activation is registration-only:
    # mere presence on disk never activates an
    # extension, so the install path is responsible for registering the defaults.
    # The command is idempotent (the seededDefaults ledger gates each id), so a
    # re-run never resurrects a default the user removed and a second invocation
    # is a harmless no-op. Non-fatal: a seeding hiccup leaves wiqd installed and
    # the user can recover with `wiqd doctor` / `wiqd ext add`.
    $r = Invoke-WiqdInstalled -Arguments @('ext', 'seed-defaults')
    if ($r.Failed) {
        Write-Warn "Could not seed default extensions automatically."
        Write-Hint "Run 'wiqd doctor' to restore them, or 'wiqd ext add <id>' per default."
        return $false
    }
    Write-Ok "Default extensions registered"
    return $true
}

# Renders the post-install dependency verdict for the downstream CLIs, sourced
# from `wiqd doctor --json` so the installer and doctor never disagree on presence.
# Severity is row-owned, NOT taken from doctor's status: a missing REQUIRED
# lifecycle backend is fatal and the caller must stop the install; a missing OPTIONAL dep
# (eval/workiq/EULA) degrades gracefully and only warns. Returns $true to
# continue, $false when a required dependency is missing (caller exits 1).
# Fails closed with the canonical reinstall hint when the probe is unavailable
# or its JSON can't be parsed because the required lifecycle backend cannot be verified.
function Show-DependencyStatus {
    # Ordered display rows. `Keys` maps onto the doctor check `name`s: the
    # healthy workiq probe is named "workiq --json", but a missing one collapses
    # to "workiq", so both names are accepted for the workiq row. Optional rows
    # use `ExtensionId` when doctor omits their check; emitted failures use
    # doctor's own trimmed message.
    $optionalRows = @(
        @{ Keys = @('runevals');                Label = 'runevals';    Required = $false; OkWord = 'Installed'; Note = '(optional - needed for `wiqd agent eval`)'; ExtensionId = 'microsoft.eval';   ReRun = $true; FirstUseCommand = 'wiqd agent eval'; OverrideEnv = 'M365_COPILOT_EVAL_PATH' }
        @{ Keys = @('workiq --json', 'workiq'); Label = 'workiq';      Required = $false; OkWord = 'Installed'; Note = '(optional - needed for `wiqd agent` commands)'; ExtensionId = 'microsoft.workiq'; ReRun = $true; FirstUseCommand = 'wiqd agent list'; OverrideEnv = 'WORKIQ_PATH' }
        @{ Keys = @('workiq EULA', 'workiq');   Label = 'workiq EULA'; Required = $false; OkWord = 'Accepted';  Note = '';                                            ExtensionId = 'microsoft.workiq'; ReRun = $false }
    )

    $probe = Invoke-WiqdInstalled -Arguments @('doctor', '--json')
    $checks = $null
    if ($probe.StdOut.Count -gt 0) {
        try {
            $checks = (($probe.StdOut -join "`n") | ConvertFrom-Json).data.checks
        } catch {
            $checks = $null
        }
    }
    if (-not $checks) {
        Write-Err "Could not verify required downstream components."
        Write-Hint "Re-run: npm install -g @microsoft/wiqd"
        return $false
    }

    $nodeCheck = @($checks | Where-Object { [string]$_.name -eq 'Node.js' }) | Select-Object -First 1
    $runtimeVersion = $null
    if ($nodeCheck -and [version]::TryParse(([string]$nodeCheck.version -replace '^v', ''), [ref]$runtimeVersion) -and $runtimeVersion -lt $MinNodeVersion) {
        $runtimePath = if ($nodeCheck.PSObject.Properties['executablePath']) { [string]$nodeCheck.executablePath } else { '' }
        $location = if ($runtimePath) { " at $runtimePath" } else { '' }
        Write-Err "wiqd uses unsupported Node.js v$runtimeVersion$location. Requires $MinNodeVersion+."
        Write-Hint "Update this Node.js to $MinNodeVersion or later, then retry."
        return $false
    }
    if ($nodeCheck -and [string]$nodeCheck.status -eq 'error') {
        Write-Err ([string]$nodeCheck.message)
        Write-Hint "Update this Node.js to $MinNodeVersion or later, then retry."
        return $false
    }

    $extensionsCheck = @($checks | Where-Object { [string]$_.name -eq 'Extensions' }) | Select-Object -First 1
    $coreActive = $false
    $coreInactive = $false
    if (($null -ne $extensionsCheck) -and ([string]$extensionsCheck.status -ne 'error') -and ([string]$extensionsCheck.message -match '(?:^|;\s*)\d+ active \(([^)]*)\)')) {
        $activeIds = @($Matches[1] -split ',' | ForEach-Object { $_.Trim() })
        $coreActive = $activeIds -ccontains 'microsoft.wiqd.core'
    }
    if (($null -ne $extensionsCheck) -and ([string]$extensionsCheck.message -match '(?:^|;\s*)\d+ inactive \(([^)]*)\)')) {
        $inactiveIds = @($Matches[1] -split ',' | ForEach-Object { $_.Trim() })
        $coreInactive = $inactiveIds -ccontains 'microsoft.wiqd.core'
    }
    if (-not $coreActive) {
        if ($coreInactive) {
            Write-Err "Lifecycle backend extension is inactive."
            Write-Hint "Re-run: wiqd ext add microsoft.wiqd.core"
            return $false
        }
        Write-Err "Could not determine the active lifecycle backend from wiqd doctor."
        Write-Hint "Run 'wiqd doctor' and ensure microsoft.wiqd.core is active."
        return $false
    }

    $backendRow = @{ Keys = @('Extensions'); Label = 'fx-core'; Required = $true; OkWord = 'Active'; Note = '(required for `wiqd plugin` and `wiqd agent` commands)'; ReRun = $true; ActiveExtensionId = 'microsoft.wiqd.core' }
    $rows = @($backendRow) + $optionalRows

    # Materialize the checks as an ordered list so rows can consume matches
    # positionally. This matters when workiq is MISSING: doctor collapses BOTH
    # the "workiq --json" and "workiq EULA" checks to the bare name "workiq", so
    # a name→single-value map would lose one. Consuming in declaration order
    # (probe before EULA) assigns each collapsed "workiq" entry to the right row.
    $checkList = @($checks)
    $consumed = New-Object 'bool[]' $checkList.Count

    $labelWidth = (($rows | ForEach-Object { $_.Label.Length } | Measure-Object -Maximum).Maximum) + 2
    $contIndent = ' ' * ($labelWidth + 6)  # aligns wrapped lines under the message column

    $resolved = @()
    $allOk = $true
    $fatal = $false
    foreach ($row in $rows) {
        $check = $null
        for ($i = 0; $i -lt $checkList.Count; $i++) {
            if ($consumed[$i]) { continue }
            if ($row.Keys -contains [string]$checkList[$i].name) {
                $check = $checkList[$i]
                $consumed[$i] = $true
                break
            }
        }
        if ($row.ActiveExtensionId) {
            $activeIds = @()
            if (($null -ne $check) -and ([string]$check.status -ne 'error') -and ([string]$check.message -match '(?:^|;\s*)\d+ active \(([^)]*)\)')) {
                $activeIds = @($Matches[1] -split ',' | ForEach-Object { $_.Trim() })
            }
            $isOk = $activeIds -ccontains $row.ActiveExtensionId
        } else {
            $isOk = ($null -ne $check) -and ([string]$check.status -eq 'ok')
        }
        if (-not $isOk) {
            $allOk = $false
            if ($row.Required) { $fatal = $true }
        }
        $resolved += @{ Row = $row; Check = $check; IsOk = $isOk }
    }

    Write-Host ""
    if ($allOk) {
        Write-Host " ✓ All required components are installed and ready." -ForegroundColor Green
    } elseif ($fatal) {
        Write-Host " ⚠ Setup incomplete." -ForegroundColor Yellow
        Write-Host " Required components are missing; repair them before using wiqd." -ForegroundColor Yellow
    } else {
        Write-Host " ⚠ Optional components need attention." -ForegroundColor Yellow
        Write-Host " wiqd is installed; affected optional commands may be unavailable." -ForegroundColor Yellow
    }

    foreach ($item in $resolved) {
        $row = $item.Row
        $label = ($row.Label + ':').PadRight($labelWidth)
        if ($item.IsOk) {
            $text = "   ✓ $label $($row.OkWord)"
            if ($row.Note) { $text += "  $($row.Note)" }
            Write-Host $text -ForegroundColor Green
            continue
        }

        # Not OK: required rows are a red ✗, optional rows a yellow ⚠.
        $icon = if ($row.Required) { '✗' } else { '⚠' }
        $color = if ($row.Required) { 'Red' } else { 'DarkYellow' }
        $lead = if (($null -eq $item.Check) -and $row.ExtensionId) {
            "Extension check unavailable ($($row.ExtensionId) is inactive)."
        } elseif ($null -eq $item.Check) {
            "Required doctor check unavailable."
        } else {
            Get-ShortDoctorMessage $item.Check
        }
        Write-Host "   $icon $label $lead" -ForegroundColor $color
        if ($row.ReRun) {
            $repair = if (($null -ne $item.Check) -and $row.FirstUseCommand) {
                if ([string]$item.Check.status -eq 'error') {
                    switch ([string]$item.Check.remediation) {
                        'clear-managed-override' {
                            "clear or correct $($row.OverrideEnv), then run wiqd doctor"
                        }
                        'reinstall-host' {
                            'npm uninstall -g @microsoft/wiqd, then re-run this installer'
                        }
                        'managed-install-diagnostics' {
                            'wiqd doctor --verbose'
                        }
                        default {
                            'wiqd doctor'
                        }
                    }
                } else {
                    [string]$row.FirstUseCommand
                }
            } elseif (($null -eq $item.Check) -and $row.ExtensionId) {
                "wiqd ext add $($row.ExtensionId)"
            } else {
                'npm install -g @microsoft/wiqd'
            }
            Write-Host "${contIndent}Re-run: " -ForegroundColor Gray -NoNewline
            Write-Host $repair -ForegroundColor Cyan
        }
    }
    Write-Host ""

    return -not $fatal
}

# Trims a doctor check message to its lead clause for compact install-time
# display: cuts at the first em-dash or sentence boundary so a long remediation
# message collapses to e.g. "workiq not found" / "EULA not accepted".
function Get-ShortDoctorMessage {
    param($check)
    if (-not $check) { return 'Not available' }
    $msg = [string]$check.message
    if (-not $msg) { return 'Not available' }
    $msg = ($msg -split ' — ')[0]
    $msg = ($msg -split '\. ')[0]
    return $msg.Trim()
}


function Get-NodeVersion {
    try {
        $nodeCommand = Get-Command node -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $nodeCommand -or -not (Test-Path -LiteralPath $nodeCommand.Source -PathType Leaf)) { return $null }
        $script:NodeExe = $nodeCommand.Source
        $r = Invoke-Native { & $script:NodeExe --version }
        if ($r.Failed) { return $null }
        $raw = if ($r.StdOut.Count -gt 0) { $r.StdOut[0] } else { '' }
        if ($raw -match 'v?(\d+\.\d+\.\d+)') { return [version]$Matches[1] }
    } catch { }
    return $null
}

function Get-NpmGlobalPackageVersion {
    param($package)
    try {
        # --loglevel=error suppresses npm warnings on stderr (defense in depth);
        # Invoke-Native splits stdout from stderr so stray warnings can never
        # pollute the JSON parse downstream.
        $r = Invoke-Native { & $script:NpmExe list -g $package --json --depth=0 --loglevel=error }
        if ($r.StdOut.Count -eq 0) { return $null }
        $json = ($r.StdOut -join "`n") | ConvertFrom-Json
        $deps = $json.dependencies
        if ($deps -and $deps.PSObject.Properties[$package]) {
            return $deps.PSObject.Properties[$package].Value.version
        }
    } catch { }
    return $null
}

function Get-WiqdTarballMetadata {
    param([Parameter(Mandatory)][string]$Path)
    $directory = Join-Path ([IO.Path]::GetTempPath()) ("wiqd-tarball-probe-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
    try {
        Push-Location -LiteralPath $directory
        try { $result = Invoke-Native { & $script:NpmExe pack $Path --ignore-scripts --dry-run --json --loglevel=error } }
        finally { Pop-Location }
        if ($result.Failed -or $result.StdOut.Count -eq 0) { return $null }
        $rows = @(($result.StdOut -join "`n") | ConvertFrom-Json -ErrorAction Stop)
        if ($rows.Count -ne 1) { return $null }
        $metadata = $rows[0]
        $files = @($metadata.files | ForEach-Object { [string]$_.path })
        if ([string]$metadata.name -ne '@microsoft/wiqd' -or [string]::IsNullOrWhiteSpace([string]$metadata.version) -or
            $files -notcontains 'extensions/wiqd-ext-core/wiqd-extension.json' -or
            $files -notcontains 'extensions/wiqd-ext-core/dist/index.js') { return $null }
        return [pscustomobject]@{ Version = [string]$metadata.version; Files = $files }
    } catch { return $null }
    finally { Remove-Item -LiteralPath $directory -Recurse -Force -ErrorAction SilentlyContinue }
}

function Get-TargetVersion {
    param([string]$Version, [string]$Package)
    $requested = ($Version -replace '^v', '')
    if ($requested -eq 'dev') { $requested = 'alpha' }
    if ($requested -match '^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$') { return $requested }
    $directory = Join-Path ([IO.Path]::GetTempPath()) ("wiqd-npm-" + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
    try {
        Push-Location -LiteralPath $directory
        try { $result = Invoke-Native { & $script:NpmExe view "$Package@$requested" version --json --loglevel=error } }
        finally { Pop-Location }
        if ($result.Failed) { throw "Unable to resolve npm version or channel '$requested'. Check your registry and retry." }
        $resolved = ($result.StdOut -join "`n") | ConvertFrom-Json -NoEnumerate
        if ($resolved -isnot [string] -or $resolved -notmatch '^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?$') { throw "npm version or channel '$requested' did not resolve to one concrete version." }
        if ($requested -eq 'alpha' -and $resolved -notmatch '^\d+\.\d+\.\d+-alpha\.') { throw "npm alpha channel points to non-alpha version '$resolved'." }
        return $resolved
    } finally { Remove-Item -LiteralPath $directory -Recurse -Force -ErrorAction SilentlyContinue }
}

function Remove-WiqdPowerShellShim {
    try {
        if (-not $script:NpmExe) {
            return
        }

        $r = Invoke-Native { & $script:NpmExe config get prefix --loglevel=error }
        $npmPrefix = if ($r.StdOut.Count -gt 0) { $r.StdOut[0] } else { '' }
        if ([string]::IsNullOrWhiteSpace($npmPrefix) -or $npmPrefix -eq "undefined" -or $npmPrefix -eq "null") {
            return
        }

        # npm owns both launcher files. Remove only the selected-prefix .ps1
        # launcher so restrictive execution policy selects npm's .cmd sibling;
        # never rewrite launcher bytes or inspect unrelated prefixes.
        $ps1Shim = Join-Path $npmPrefix.Trim() "wiqd.ps1"
        Remove-Item $ps1Shim -Force -ErrorAction SilentlyContinue
    } catch {
        # Best-effort cleanup. Missing shims or prefix lookup failures should not
        # block the install because the .cmd shim remains available.
    }
}

function Write-WiqdQuickstart {
    $copilotPresent = Test-CommandExists 'copilot'
    $claudePresent = Test-CommandExists 'claude'
    $opencodePresent = Test-CommandExists 'opencode'
    $pluginReady = $script:PluginInstallSucceeded -and -not $script:PluginInstallFailed -and -not $script:PluginInstallCancelled -and -not $script:PluginInstallSkipped
    Write-Host " Quick Start:" -ForegroundColor Cyan
    Write-Host "   wiqd plugin create --name my-plugin            Create a new plugin" -ForegroundColor White
    Write-Host "   cd my-plugin                                  Enter the plugin project" -ForegroundColor White
    Write-Host "   wiqd plugin validate                          Validate your plugin" -ForegroundColor White
    Write-Host "   wiqd plugin provision --env local              Provision to your tenant (local env)" -ForegroundColor White
    Write-Host ""
    foreach ($notice in $script:PluginNotices) { Write-Host $notice -ForegroundColor Yellow }
    if ($pluginReady -and ($copilotPresent -or $claudePresent -or $opencodePresent)) {
        Write-Host " Start a new host session to use the WIQD plugin." -ForegroundColor Cyan
        if ($copilotPresent) {
            Write-Host " Or with Copilot CLI (interactive mode):" -ForegroundColor Cyan
            Write-Host "   copilot -i `"create a new standalone plugin`"" -ForegroundColor White
            Write-Host "   copilot -i `"validate my plugin`"" -ForegroundColor White
            Write-Host "   copilot -i `"provision my plugin in the local environment`"" -ForegroundColor White
            Write-Host ""
        } elseif ($claudePresent) {
            Write-Host " Open Claude Code to use the WIQD plugin." -ForegroundColor Cyan
            Write-Host ""
        }
        if ($opencodePresent) {
            Write-Host " OpenCode: start a new session and use @wiqd to load the public skill." -ForegroundColor Cyan
            Write-Host ""
        }
    } elseif (-not $script:PluginInstallCancelled) {
        if ($opencodePresent) {
            Write-Host " OpenCode: resolve the reported cause, then rerun this installer without -SkipPlugin." -ForegroundColor Cyan
        }
        if ($copilotPresent -or $claudePresent -or -not $opencodePresent) {
            if (-not $copilotPresent -and -not $claudePresent -and -not $opencodePresent) {
                Write-Host " First install Copilot CLI, Claude Code, or OpenCode." -ForegroundColor Cyan
            }
            Write-Host " Manual plugin setup (choose the host needing setup):" -ForegroundColor Cyan
            Write-Host " Resolve any reported errors or source conflicts first." -ForegroundColor Yellow
            Write-Host " Copilot (Awesome Copilot):" -ForegroundColor Cyan
            Write-Host "   copilot plugin install wiqd@awesome-copilot" -ForegroundColor White
            Write-Host " Copilot alternative:" -ForegroundColor Cyan
            Write-Host "   copilot plugin marketplace add microsoft/wiqd" -ForegroundColor White
            Write-Host "   copilot plugin install wiqd@wiqd" -ForegroundColor White
            Write-Host " Claude Code:" -ForegroundColor Cyan
            Write-Host "   claude plugin marketplace add microsoft/wiqd" -ForegroundColor White
            Write-Host "   claude plugin install wiqd@wiqd" -ForegroundColor White
            Write-Host ""
        }
    }
    Write-Host " Documentation:" -ForegroundColor Cyan
    Write-Host "   https://aka.ms/wiqd/docs" -ForegroundColor White
    Write-Host ""
}


function Save-WiqdInstallProvenance {
    param([string]$HomeDirectory = $HOME)

    $url = 'https://aka.ms/wiqd/install.ps1'
    $arguments = @()
    $temporaryPath = $null
    try {
        $directory = Join-Path $HomeDirectory '.wiqd'
        [System.IO.Directory]::CreateDirectory($directory) | Out-Null
        $temporaryPath = Join-Path $directory ('.install-method.' + [guid]::NewGuid().ToString('N') + '.tmp')
        $marker = @{
            version = 1
            method = 'bootstrap'
            vscodeEdition = if ($Insiders) { 'insiders' } else { 'stable' }
            installer = @{ url = $url; args = $arguments }
        }
        [System.IO.File]::WriteAllText($temporaryPath, ($marker | ConvertTo-Json -Depth 3), [System.Text.UTF8Encoding]::new($false))
        [System.IO.File]::Move($temporaryPath, (Join-Path $directory 'install-method.json'), $true)
        return $true
    } catch {
        Write-Err "Could not save install provenance. Re-run your intended installer: $_"
        return $false
    } finally {
        if ($temporaryPath -and [System.IO.File]::Exists($temporaryPath)) {
            [System.IO.File]::Delete($temporaryPath)
        }
    }
}

function Test-WiqdUpdateResultPath {
    param(
        [string]$Path = $UpdateResultPath,
        [string]$HomeDirectory = $HOME
    )

    if ([string]::IsNullOrEmpty($Path)) { return $false }
    try {
        $expectedDirectory = [System.IO.Path]::GetFullPath((Join-Path $HomeDirectory '.wiqd')).TrimEnd('\', '/')
        $fullPath = [System.IO.Path]::GetFullPath($Path)
        if (-not [string]::Equals([System.IO.Path]::GetDirectoryName($fullPath).TrimEnd('\', '/'), $expectedDirectory, [System.StringComparison]::OrdinalIgnoreCase)) {
            return $false
        }
        if ([System.IO.Path]::GetFileName($fullPath) -notmatch '^\.update-result\.[0-9a-f]{32}\.json$') {
            return $false
        }
        return -not (Test-Path -LiteralPath $fullPath)
    } catch {
        return $false
    }
}

function Set-WiqdUpdateResult {
    param(
        [ValidateSet('success', 'failed', 'skipped', 'not-available')]
        [string]$Status,
        [ValidateSet('installed', 'already-installed', 'bundled-vsix-not-found', 'install-failed', 'requested', 'cli-not-found')]
        [string]$Reason,
        [string]$Path = $UpdateResultPath,
        [string]$HomeDirectory = $HOME
    )

    if (-not (Test-WiqdUpdateResultPath -Path $Path -HomeDirectory $HomeDirectory)) {
        Write-Err 'The wiqd update result path is invalid or untrusted.'
        return $false
    }
    try {
        $payload = @{
            version = 1
            extension = @{
                status = $Status
                edition = if ($Insiders) { 'insiders' } else { 'stable' }
                reason = $Reason
            }
        } | ConvertTo-Json -Depth 3 -Compress
        $stream = [System.IO.File]::Open($Path, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        try {
            $bytes = [System.Text.UTF8Encoding]::new($false).GetBytes($payload)
            $stream.Write($bytes, 0, $bytes.Length)
        } finally {
            $stream.Dispose()
        }
        return $true
    } catch {
        Write-Err "Could not save the wiqd update result: $_"
        return $false
    }
}

# A real install is always EXECUTED (iex "& { $(irm …) }"), never dot-sourced —
# only this repo's test harness dot-sources this file to import its functions.
# Gate on BOTH the explicit opt-in AND dot-source context; an externally-set
# WIQD_INSTALLER_TEST_MODE on a real (executed) install is inert. No shippable
# sentinel value to discover or abuse.
if ($env:WIQD_INSTALLER_TEST_MODE -and $MyInvocation.InvocationName -eq '.') { return }

# The entire imperative install program is wrapped in a function that RETURNS
# its result code instead of calling `exit`. Under the canonical
# `iex "& { $(irm ...) }"` one-liner, the block runs inside the caller's
# interactive host — an `exit` anywhere in this body would terminate the
# user's whole PowerShell session instead of just this install run. The single
# terminal call site (at the very end of this file) is the only place that
# ever calls `exit`, and only when this is a real on-disk invocation.
function Invoke-WiqdInstall {
    $retiredInputs = [ordered]@{
        Source = "-Source is retired. Omit it; the installer uses npm registry acquisition by default."
        Repo = "-Repo is retired because GitHub Release acquisition is no longer supported."
        Local = "-Local is retired from bootstrap. Contributors should use .\scripts\install.ps1 -Local or -Worktree."
        NodeManager = "-NodeManager is retired. Install and select a supported Node.js runtime before running this installer."
        NodeVersion = "-NodeVersion is retired. Install Node.js $MinNodeVersion or newer before running this installer."
    }
    foreach ($entry in $retiredInputs.GetEnumerator()) {
        if ($script:InstallerBoundParameters.ContainsKey($entry.Key)) { Write-Err $entry.Value; return 1 }
    }

    if ($Tarball) {
        $tarballMatches = @(Get-ChildItem -Path $Tarball -File -ErrorAction SilentlyContinue)
        if ($tarballMatches.Count -ne 1) { Write-Err "-Tarball must identify exactly one existing .tgz package: $Tarball"; return 1 }
        $Tarball = $tarballMatches[0].FullName
        if ($Tarball -notmatch '\.tgz$') { Write-Err "-Tarball must point to a .tgz npm package: $Tarball"; return 1 }
    }

    if ($UpdateResultPath -and -not (Test-WiqdUpdateResultPath)) {
        Write-Err 'The wiqd update result path is invalid or untrusted.'
        return 1
    }


# ─────────────────────────────────────────────
# Banner — Witch hat + gradient WIQD block letters
# Matches the CLI's Banner.cs output using ANSI true-color
# ─────────────────────────────────────────────

function Show-WiqdBanner {
    $e = [char]27

    # ANSI true-color foreground helpers
    function Fg($r, $g, $b) { "$e[38;2;${r};${g};${b}m" }
    $reset = "$e[0m"

    # M365 Copilot brand palette (same RGB values as Banner.cs)
    $lime    = Fg 192 200  40
    $green   = Fg  72 168  96
    $teal    = Fg  24 168 200
    $blue    = Fg   0 144 216
    $purple  = Fg 168  72 192
    $magenta = Fg 216  72 144
    $pink    = Fg 240  72 120
    $coral   = Fg 240 120  96
    $orange  = Fg 240 144  72
    $white   = Fg 243 244 246
    $dim     = Fg 110 116 130
    $bold    = "$e[1m"

    Write-Host ""

    # Hat (per-row color matching Banner.cs)
    Write-Host " $lime               ╱╲              $reset"
    # Row 1: sparkles ✦ at col 9 (Pink), ✧ at col 23 (Lime)
    Write-Host -NoNewline " ${green}         "
    Write-Host -NoNewline "${pink}✦"
    Write-Host -NoNewline "${green}    ╱  ╲     "
    Write-Host -NoNewline "${lime}✧"
    Write-Host "${green}       $reset"
    # Row 2: sparkle ✧ at col 27 (Blue)
    Write-Host -NoNewline " ${teal}             ╱    ╲        "
    Write-Host -NoNewline "${blue}✧"
    Write-Host "${teal}   $reset"
    Write-Host " $magenta            ╱══════╲           $reset"
    # Row 4: sparkles · at col 5 (Purple), · at col 27 (Coral)
    Write-Host -NoNewline " ${blue}     "
    Write-Host -NoNewline "${purple}·"
    Write-Host -NoNewline "${blue}     ╱        ╲      "
    Write-Host -NoNewline "${coral}·"
    Write-Host "${blue}   $reset"
    Write-Host " $purple          ╱          ╲         $reset"
    Write-Host " $coral     ____╱____________╲____    $reset"
    Write-Host " $orange    ╱______________________╲   $reset"
    Write-Host ""

    # WIQD block letters — 7-stop gradient sampled per character column
    $wiqdLines = @(
        "  ██╗    ██╗██╗ ██████╗ ██████╗ "
        "  ██║    ██║██║██╔═══██╗██╔══██╗"
        "  ██║ █╗ ██║██║██║   ██║██║  ██║"
        "  ██║███╗██║██║██║▄▄ ██║██║  ██║"
        "  ╚███╔███╔╝██║╚██████╔╝██████╔╝"
        "   ╚══╝╚══╝ ╚═╝ ╚══▀▀═╝ ╚═════╝ "
    )

    # Gradient stops: LIME → GREEN → TEAL → BLUE → PURPLE → MAGENTA → CORAL
    $stops = @(
        @(192, 200,  40), @( 72, 168,  96), @( 24, 168, 200),
        @(  0, 144, 216), @(168,  72, 192), @(216,  72, 144),
        @(240, 120,  96)
    )

    foreach ($line in $wiqdLines) {
        $sb = [System.Text.StringBuilder]::new(" ")
        $maxC = $line.Length
        for ($c = 0; $c -lt $maxC; $c++) {
            $ch = $line[$c]
            if ($ch -eq ' ') {
                [void]$sb.Append(' ')
            } else {
                # Linearly interpolate between gradient stops
                $pos = if ($maxC -gt 1) { ($c / ($maxC - 1)) * ($stops.Count - 1) } else { 0 }
                $idx = [math]::Floor($pos)
                $frac = $pos - $idx
                if ($idx -ge $stops.Count - 1) { $idx = $stops.Count - 2; $frac = 1.0 }
                $a = $stops[$idx]; $b = $stops[$idx + 1]
                $r = [int]($a[0] + ($b[0] - $a[0]) * $frac)
                $g = [int]($a[1] + ($b[1] - $a[1]) * $frac)
                $bl = [int]($a[2] + ($b[2] - $a[2]) * $frac)
                [void]$sb.Append("$e[38;2;${r};${g};${bl}m$ch")
            }
        }
        [void]$sb.Append($reset)
        Write-Host $sb.ToString()
    }

    Write-Host ""
    Write-Host "   ${purple}▸${reset} ${bold}${white}Work IQ Dev Tools${reset}  ${dim}v${script:WiqdVersion}$reset"
    Write-Host "     ${dim}github.com/microsoft/wiqd${reset}"
    Write-Host ""
}

Show-WiqdBanner

# ─────────────────────────────────────────────
# EULA acceptance prompt — before any real work
# ─────────────────────────────────────────────
# On a fresh install the user hasn't accepted wiqd's EULA yet, so the first
# product command would be rejected by the gate. We fold the acceptance into
# the installer's own interactive flow: show the current terms, prompt
# accept/decline, and (after a successful install) persist the acceptance via
# the hidden --installer-stamp flag. On upgrade, when the current EULA version
# is already accepted, we skip the prompt entirely.

function Read-WiqdUpdateEulaResponse {
    param([string]$TargetVersion)
    if ($script:ForceNonInteractive -or $env:CI -or $env:WIQD_INSTALLER_NON_INTERACTIVE -or
        $TargetVersion -cne $script:WiqdVersion -or
        $script:UpdateEulaStdio -cnotmatch '^[0-9a-f]{32}$' -or
        -not [Console]::IsInputRedirected -or -not [Console]::IsOutputRedirected) {
        return 'non-interactive'
    }

    $nonce = $script:UpdateEulaStdio
    try {
        $request = @{
            release = $TargetVersion
            id = $script:WiqdEulaId
            version = $script:WiqdEulaVersion
            url = 'https://aka.ms/wiqd/eula'
        } | ConvertTo-Json -Compress
        [Console]::Out.WriteLine("WIQD_EULA_REQUEST $nonce $request")
        [Console]::Out.Flush()
        $reply = [Console]::ReadLine()
        if ($reply -ceq "$nonce accept") { return 'accepted' }
        if ($reply -ceq "$nonce decline") { return 'declined' }
        return 'non-interactive'
    } catch [IO.IOException] {
        Write-Warn "Could not obtain EULA consent from wiqd update."
        return 'non-interactive'
    }
}

function Test-WiqdInstallerEulaMatch {
    param([string]$ExpectedRelease)
    try {
        $result = Invoke-WiqdInstalled -Arguments @('eula', 'status', '--json')
        $status = ($result.StdOut -join "`n") | ConvertFrom-Json -NoEnumerate
        if ($status -is [array] -or $status -isnot [pscustomobject]) { throw 'Invalid EULA status envelope.' }
        $report = $null
        if ($result.ExitCode -eq 0 -and $status.status -is [string] -and $status.status -ceq 'success') {
            $report = $status.data
        } elseif ($result.ExitCode -eq 2 -and $status.status -is [string] -and $status.status -ceq 'error' -and
            $status.error -isnot [array] -and $status.error.data.tools -is [array] -and
            $status.exitCode -eq 2 -and $status.error.code -ceq 'EULA_STATUS_BINARY_UNRESOLVED' -and
            @($status.error.data.tools | Where-Object state -eq 'binary-unresolved').Count -gt 0) {
            $report = $status.error.data
        }
        if ($report -is [array] -or $report -isnot [pscustomobject]) { throw 'Invalid EULA status report.' }
        $row = $report.wiqd
        if ($row -isnot [array] -and $row -is [pscustomobject] -and $row.tool -ceq 'wiqd' -and $row.state -cin @('accepted', 'unaccepted') -and
            $row.id -is [string] -and $row.version -is [string] -and
            $row.id -ceq $script:WiqdEulaId -and $row.version -ceq $script:WiqdEulaVersion -and
            (-not $ExpectedRelease -or ($row.cliVersion -is [string] -and $row.cliVersion -ceq $ExpectedRelease))) {
            return $true
        }
    } catch {
        # Unverifiable target terms cannot authorize a consent write.
    }
    Write-Warn "Installed CLI terms differ from the installer or could not be verified; acceptance was not recorded."
    Write-Hint "Run 'wiqd eula accept wiqd' to review and accept the installed CLI's terms."
    return $false
}

function Read-EulaAcceptance {
    param([string]$TargetVersion)
    # Registry replication can lag the installer; release versions are not terms versions.
    $canReuseInstallerTerms = -not $Tarball -or $TargetVersion -ceq $script:WiqdVersion
    # A different installed CLI may already have accepted this release's terms.
    if (Get-Command wiqd -ErrorAction SilentlyContinue) {
        try {
            $statusProbe = Invoke-WiqdProbe { & wiqd eula status --json }
            $statusJson = $statusProbe.StdOut -join "`n" | ConvertFrom-Json
            $wiqdRow = $null
            if ($statusProbe.ExitCode -eq 0 -and $statusJson.status -eq 'success') {
                $wiqdRow = $statusJson.data.wiqd
            } elseif ($statusProbe.ExitCode -eq 2 -and $statusJson.status -eq 'error' -and
                $statusJson.exitCode -eq 2 -and $statusJson.error.code -eq 'EULA_STATUS_BINARY_UNRESOLVED' -and
                @($statusJson.error.data.tools | Where-Object state -eq 'binary-unresolved').Count -gt 0) {
                $wiqdRow = $statusJson.error.data.wiqd
            }
            if ($wiqdRow) {
                if ($wiqdRow -and $wiqdRow.tool -eq 'wiqd' -and $wiqdRow.state -eq 'accepted' -and
                    $canReuseInstallerTerms -and
                    $wiqdRow.id -is [string] -and $wiqdRow.version -is [string] -and
                    $wiqdRow.id -ceq $script:WiqdEulaId -and
                    $wiqdRow.version -ceq $script:WiqdEulaVersion) {
                    return 'already-accepted'
                }
                if ($wiqdRow -and $wiqdRow.tool -ceq 'wiqd' -and $wiqdRow.state -ceq 'accepted' -and
                    $canReuseInstallerTerms -and
                    $script:WiqdEulaId -ceq 'wiqd' -and $script:WiqdEulaVersion -ceq '2' -and
                    -not (@($wiqdRow.PSObject.Properties.Name) | Where-Object { $_ -in @('id', 'version', 'cliVersion') })) {
                    # Only these historical stable tags are verified to share the current terms.
                    $versionProbe = Invoke-WiqdProbe { & wiqd --version --no-banner }
                    if ($versionProbe.ExitCode -eq 0 -and $versionProbe.StdOut.Count -eq 1 -and
                        $versionProbe.StdOut[0].Trim() -cmatch '^0\.(?:7\.[01]|9\.0|1[01]\.0|12\.[0-2]|13\.[01]|1[4-9]\.0|2[0-5]\.0)$') {
                        return 'already-accepted'
                    }
                }
            }
        } catch {
            # wiqd not functional or too old — fall through to prompt.
        }
    }

    if ($script:UpdateEulaStdio) {
        return Read-WiqdUpdateEulaResponse -TargetVersion $TargetVersion
    }

    if (-not (Test-IsInstallerInteractive)) {
        Write-Warn "EULA acceptance required but installer is running non-interactively."
        Write-Hint "Re-run the installer in an interactive terminal to accept the EULA."
        return 'non-interactive'
    }

    Write-Host ""
    Write-Host " WIQD terms" -ForegroundColor Yellow
    Write-Host "   Review the agreement before continuing." -ForegroundColor White
    Write-Host "   EULA: https://aka.ms/wiqd/eula" -ForegroundColor Cyan
    Write-Host ""
    Write-Host " Choose how to proceed:" -ForegroundColor White
    Write-Host "   [a] Accept the EULA and continue installing" -ForegroundColor White
    Write-Host "   [c] Cancel and exit" -ForegroundColor White
    Write-Host ""

    $prompt = " Your choice [default: a]: "
    $reply = Read-Host -Prompt $prompt
    if ([string]::IsNullOrWhiteSpace($reply)) { $reply = 'a' }

    switch ($reply.Trim().ToLowerInvariant()) {
        'a' { return 'accepted' }
        default { return 'declined' }
    }
}


# Determine total steps
$totalSteps = 3
if (-not $SkipVSCode) { $totalSteps++ }
if (-not $SkipPlugin) { $totalSteps++ }

# ─────────────────────────────────────────────
# Step 1: Ensure Node.js
# ─────────────────────────────────────────────

Write-Step 1 $totalSteps "Checking Node.js..."

# Caller-provided Node/npm is a hard precondition. Bootstrap never installs,
# upgrades, selects, or activates a runtime and never mutates PATH or profiles.
$nodeVer = Get-NodeVersion
if (-not $nodeVer) {
    Write-Err "Node.js $MinNodeVersion or newer is required but no launchable node executable was found."
    Write-Hint "Install Node.js from https://nodejs.org/, ensure node is on PATH, then rerun this installer."
    return 1
}
if ($nodeVer -lt $MinNodeVersion) {
    Write-Err "Node.js v$nodeVer is unsupported; wiqd requires v$MinNodeVersion or newer."
    Write-Hint "Upgrade Node.js, ensure the selected runtime is on PATH, then rerun this installer."
    return 1
}
Write-Ok "Node.js v$nodeVer detected"
$npmCmd = Get-Command npm.cmd -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $npmCmd) { $npmCmd = Get-Command npm -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1 }
$script:NpmExe = if ($npmCmd) { $npmCmd.Source } else { $null }
if (-not $script:NpmExe) {
    Write-Err "npm is required but no launchable npm executable was found."
    Write-Hint "Repair the Node.js installation or PATH, then rerun this installer."
    return 1
}
$npmVerResult = Invoke-Native { & $script:NpmExe --version }
if ($npmVerResult.Failed -or $npmVerResult.StdOut.Count -eq 0) {
    Write-Err "npm was found but could not be launched successfully."
    Write-Hint "Repair the Node.js/npm installation or PATH, then rerun this installer."
    return 1
}
Write-Ok "npm v$($npmVerResult.StdOut[0].Trim()) ready"
Show-NpmConfigDeprecationWarning

# ─────────────────────────────────────────────
# Step 2: Install wiqd (npm global)
# ─────────────────────────────────────────────

Write-Step 2 $totalSteps "Installing wiqd CLI..."

$tarballMetadata = $null
if ($Tarball) {
    $tarballMetadata = Get-WiqdTarballMetadata -Path $Tarball
    if (-not $tarballMetadata) {
        Write-Err "The supplied tarball is not a valid @microsoft/wiqd package with the required host payload."
        return 1
    }
    $targetVersion = $tarballMetadata.Version
} else {
    try { $targetVersion = Get-TargetVersion -Version $Version -Package $WiqdPackage }
    catch {
        Write-Err $_.Exception.Message
        return 1
    }
}
$eulaChoice = Read-EulaAcceptance -TargetVersion $targetVersion
if ($eulaChoice -eq 'declined' -or $eulaChoice -eq 'non-interactive') {
    Write-Warn "Cannot proceed without EULA acceptance for the selected candidate. Nothing was installed."
    if ($script:UpdateEulaStdio) {
        if ($eulaChoice -eq 'declined') { return 130 }
        return 10
    }
    return 1
}
$currentVersion = Get-NpmGlobalPackageVersion $WiqdPackage
$skipInstall = -not $Tarball -and $currentVersion -and -not $Force -and $currentVersion -eq $targetVersion
if ($skipInstall) { Write-Info "Found wiqd v$currentVersion — verifying..."; Write-Hint "Use -Force to reinstall" }
else {
    if ($currentVersion) { Write-Info "Updating wiqd (current: v$currentVersion)..." }
    $hostPackageSpec = if ($Tarball) { $Tarball } else { "${WiqdPackage}@$targetVersion" }
    $installOk = Install-NpmGlobalPackages -Packages @($hostPackageSpec) -DisplayName 'wiqd'
    if (-not $installOk) {
        Write-Err "wiqd package installation failed. No alternate source was attempted."
        return 1
    }
}
# npm's version metadata can survive an interrupted extraction. Diagnose the
# payload before resolving or executing a launcher that depends on those files.
if (-not (Confirm-WiqdInstallComplete)) { return 1 }
Remove-WiqdPowerShellShim
$script:WiqdLauncher = Get-WiqdInstalledLauncher
if (-not $script:WiqdLauncher) { Write-WiqdLauncherRepair; return 1 }
try {
    $versionProbe = Invoke-WiqdInstalled -Arguments @('--version')
} catch {
    Write-WiqdLauncherRepair
    return 1
}
if ($versionProbe.ExitCode -eq 130) { return 130 }
if ($versionProbe.Failed -or $versionProbe.StdOut.Count -eq 0) { Write-WiqdLauncherRepair; return 1 }
$installedWiqdVersion = $versionProbe.StdOut[0].Trim()
if ($installedWiqdVersion -ne $targetVersion) { Write-Err "Requested wiqd v$targetVersion, but npm reports v$installedWiqdVersion installed."; return 1 }
Write-Ok "wiqd installed: $installedWiqdVersion"


# The private wrapper can cause npm to regenerate launchers. Re-apply the
# selected-prefix execution-policy safeguard after the final npm operation.
if (-not (Confirm-WiqdInstallComplete)) { return 1 }
Remove-WiqdPowerShellShim
$script:WiqdLauncher = Get-WiqdInstalledLauncher
if (-not $script:WiqdLauncher) {
    Write-WiqdLauncherRepair
    return 1
}
Show-WiqdLauncherPathWarning

# ─────────────────────────────────────────────
# Step 3: Verify installation
# ─────────────────────────────────────────────
#
# Eval and Work IQ are managed by their extension
# payloads and intentionally stay off PATH. Doctor reconciles active owners here;
# related commands retry the same lifecycle if this verification was incomplete.

Write-Step 3 $totalSteps "Verifying installation..."

$installSuccess = $false

try {
    $r = Invoke-WiqdInstalled -Arguments @('--version')
    if ($r.ExitCode -eq 130) { return 130 }
    $wiqdCheck = if ($r.StdOut.Count -gt 0) { $r.StdOut[0] } else { $null }
    if ($r.ExitCode -eq 0 -and $wiqdCheck) {
        $installedWiqdVersion = $wiqdCheck.Trim()
        Write-Ok "wiqd CLI: $installedWiqdVersion"
        $installSuccess = $true
        # Seed the default extension registrations now that the host is on PATH.
        # Registration-only activation means the defaults are inert until the
        # install path registers them; do it before the plugin step so the
        # plugin composes from the active set. Non-fatal.
        Invoke-WiqdSeedDefaults | Out-Null
    } else {
        Write-WiqdLauncherRepair
        return 1
    }
} catch {
    Write-WiqdLauncherRepair
    return 1
}

# A missing REQUIRED dependency (the fx-core backend) is fatal: stop before the VS Code /
# plugin steps so the user fixes the broken install first.
if (-not (Show-DependencyStatus)) {
    return 1
}

# Stamp only the reviewed terms, before invoking EULA-gated host integrations.
$eulaNotSaved = $false
if ($eulaChoice -eq 'accepted') {
    $expectedEulaRelease = if ($script:UpdateEulaStdio) { $targetVersion } else { '' }
    if (Test-WiqdInstallerEulaMatch -ExpectedRelease $expectedEulaRelease) {
        try {
            $stamp = Invoke-WiqdInstalled -Arguments @('eula', 'accept', 'wiqd', '--installer-stamp')
            $eulaNotSaved = $stamp.Failed
        } catch {
            $eulaNotSaved = $true
        }
        if ($eulaNotSaved) {
            Write-Warn "Could not save WIQD EULA acceptance."
            Write-Hint "Run 'wiqd eula accept wiqd' to review and accept the installed CLI's terms."
        }
    } else {
        $eulaNotSaved = $true
    }
}

if (-not (Save-WiqdInstallProvenance)) {
    return 1
}

# ─────────────────────────────────────────────
# Step 4: VS Code Extension (optional)
# ─────────────────────────────────────────────

if (-not $SkipVSCode) {
    $stepNum = 4
    $vscodePartialFailure = $false

    $codeCmd = if ($Insiders) { "code-insiders" } else { "code" }
    $codeName = if ($Insiders) { "VS Code Insiders" } else { "VS Code" }

    Write-Step $stepNum $totalSteps "Installing $codeName extension..."

    if (Test-CommandExists $codeCmd) {
        $rootResult = Invoke-Native { & $script:NpmExe root -g --loglevel=error }
        $npmRoot = if ($rootResult -and -not $rootResult.Failed) {
            ($rootResult.StdOut -join "`n").Trim()
        } else {
            $null
        }
        $vsixPath = if ($npmRoot) {
            Join-Path $npmRoot (Join-Path $WiqdPackage 'vsix/wiqd.vsix')
        } else {
            $null
        }

        if (-not $vsixPath -or -not (Test-Path -LiteralPath $vsixPath -PathType Leaf)) {
            if ($UpdateResultPath) {
                if (-not (Set-WiqdUpdateResult -Status 'failed' -Reason 'bundled-vsix-not-found')) { return 1 }
            }
            $vscodePartialFailure = $true
            $script:VSCodeInstallFailed = $true
            Write-Warn "Could not find the bundled VS Code extension."
            Write-Warn "Setup warning: VS Code extension"
            $rootDiagnostic = Protect-InstallerDiagnostic ($rootResult.Combined -join "`n")
            if ($rootDiagnostic) {
                foreach ($line in ($rootDiagnostic -split "`r?`n")) {
                    Write-Warn "  $line"
                }
            }
            Write-Hint "Reinstall $WiqdPackage, then re-run this installer."
        } else {
            # Check if already installed (skip the short-circuit when -Force is
            # set so the bundled VSIX is re-applied).
            $listResult = Invoke-Native { & $codeCmd --list-extensions }
            if ($listResult.ExitCode -eq 130) { return 130 }
            $extensions = $listResult.StdOut
            if (($extensions -match $VSCodeExtensionId) -and -not $Force) {
                Write-Ok "Work IQ extension already installed in $codeName"
                if ($UpdateResultPath -and -not (Set-WiqdUpdateResult -Status 'success' -Reason 'already-installed')) { return 1 }
            } else {
                if (($extensions -match $VSCodeExtensionId) -and $Force) {
                    Write-Info "Reinstalling Work IQ extension in $codeName (-Force)..."
                }
                $installResult = Invoke-Native {
                    & $codeCmd --install-extension $vsixPath --force
                }
                if (-not $installResult.Failed) {
                    Write-Ok "Work IQ extension installed in $codeName"
                    if ($UpdateResultPath -and -not (Set-WiqdUpdateResult -Status 'success' -Reason 'installed')) { return 1 }
                } else {
                    if ($installResult.ExitCode -in @(130, -1073741510)) {
                        return 130
                    }
                    if ($UpdateResultPath) {
                        if (-not (Set-WiqdUpdateResult -Status 'failed' -Reason 'install-failed')) { return 1 }
                    }
                    $vscodePartialFailure = $true
                    $script:VSCodeInstallFailed = $true
                    Write-Warn "Could not install extension."
                    Write-Warn "Setup warning: VS Code extension"
                    $installDiagnostic = Protect-InstallerDiagnostic ($installResult.Combined -join "`n")
                    if ($installDiagnostic) {
                        foreach ($line in ($installDiagnostic -split "`r?`n")) {
                            Write-Warn "  $line"
                        }
                    }
                    $quotedVsixPath = ConvertTo-SafePowerShellLiteral $vsixPath
                    if ($null -eq $quotedVsixPath) {
                        Write-Hint "Manual install command unavailable because the bundled VSIX path contains a line break. Reinstall @microsoft/wiqd in a path without line breaks, then retry."
                    } else {
                        Write-Hint "Install manually: $codeCmd --install-extension $quotedVsixPath --force"
                    }
                }
            }
        }
    } else {
        Write-Warn "$codeName not found — skipping extension install"
        $script:VSCodeInstallFailed = $true
        Write-Warn "Setup warning: VS Code extension"
        Write-Hint "Install $codeName from https://code.visualstudio.com/"
        if ($UpdateResultPath -and -not (Set-WiqdUpdateResult -Status 'not-available' -Reason 'cli-not-found')) { return 1 }
    }
} elseif ($UpdateResultPath -and -not (Set-WiqdUpdateResult -Status 'skipped' -Reason 'requested')) {
    return 1
}

# ─────────────────────────────────────────────
# Step N: Copilot CLI Plugin (automatic)
# ─────────────────────────────────────────────

if ($SkipPlugin) {
    $script:PluginInstallSkipped = $true
}

if (-not $SkipPlugin) {
    $pluginStepNum = 4
    if (-not $SkipVSCode) { $pluginStepNum = 5 }

    Write-Step $pluginStepNum $totalSteps "Installing wiqd plugin..."

    if ($installSuccess) {
        # Hosts are prerequisites, not WIQD dependencies. Marketplace hosts and
        # OpenCode's skill discovery use separate documented integration paths.
        $pluginHosts = @()
        if (Test-CommandExists 'copilot') { $pluginHosts += 'copilot' }
        if (Test-CommandExists 'claude') { $pluginHosts += 'claude' }
        if ($null -ne (Get-Command opencode -CommandType Application -ErrorAction SilentlyContinue)) { $pluginHosts += 'opencode' }

        if ($pluginHosts.Count -eq 0) {
            Write-Info "No Copilot CLI, Claude Code, or OpenCode detected — skipping host integration."
            Write-Hint "Install one, then rerun this same WIQD installer."
        } else {
            foreach ($pluginHost in $pluginHosts) {
                try {
                    $pluginInstallArgs = @('install', '--cli', $pluginHost)
                        if ($pluginHost -eq 'opencode') {
                            $pluginResult = Invoke-WiqdOpenCodeInstall
                        } else {
                            $pluginResult = Invoke-WiqdPluginHelper -Arguments $pluginInstallArgs
                        }
                    $pluginOutput = $pluginResult.Combined
                    $pluginExitCode = $pluginResult.ExitCode
                    $script:PluginNotices += @($pluginOutput | Where-Object { $_ -match 'duplicate active plugins may coexist' })
                    if ($pluginExitCode -eq 0) {
                        if (-not $pluginResult.Preserved) { Write-Ok "wiqd plugin setup completed for $pluginHost" }
                        $script:PluginInstallSucceeded = $true
                        $pluginDetail = ($pluginOutput | Out-String).Trim()
                        if ($pluginDetail) {
                            [Console]::Error.WriteLine($pluginDetail)
                        }
                    } elseif ($pluginExitCode -eq 130) {
                        Write-Warn "wiqd plugin install cancelled for $pluginHost (exit code 130)"
                        $pluginDetail = ($pluginOutput | Out-String).Trim()
                        if ($pluginDetail) {
                            Write-Warn "  $pluginDetail"
                        }
                        $script:PluginInstallCancelled = $true
                        break
                    } else {
                        Write-Warn "Could not install wiqd plugin for $pluginHost (exit code $pluginExitCode)"
                        $pluginDetail = ($pluginOutput | Out-String).Trim()
                        if ($pluginDetail) {
                            Write-Warn "  $pluginDetail"
                        }
                        Write-Hint "Fix the reported cause, then rerun this same WIQD installer."
                        $script:PluginInstallFailed = $true
                        $script:FailedPluginHosts += $pluginHost
                    }
                } catch {
                    Write-Warn "Could not install wiqd plugin for ${pluginHost}: $_"
                    Write-Hint "Fix the reported cause, then rerun this same WIQD installer."
                    $script:PluginInstallFailed = $true
                    $script:FailedPluginHosts += $pluginHost
                }
            }
        }
    } else {
        Write-Warn "Skipping plugin install — wiqd CLI not verified on PATH"
        Write-Hint "Restart your terminal, then rerun this same WIQD installer."
    }
}

# ─────────────────────────────────────────────
# Summary
# ─────────────────────────────────────────────

Write-Host ""
# The full-success banner requires BOTH the CLI-on-PATH probe AND a clean
# plugin step — a plugin failure must never be masked by "success" text, even
# though the CLI itself is fully usable (see the elseif branch below).
if ($installSuccess -and -not $script:PluginInstallFailed -and -not $script:PluginInstallCancelled -and -not $script:VSCodeInstallFailed) {
    Write-Host " ╔══════════════════════════════════════╗" -ForegroundColor Green
    Write-Host " ║    ✓ wiqd installed successfully!    ║" -ForegroundColor Green
    Write-Host " ╚══════════════════════════════════════╝" -ForegroundColor Green
    Write-Host ""

    Write-WiqdQuickstart
} elseif ($installSuccess -and $script:PluginInstallCancelled) {
    Write-Host " ╔══════════════════════════════════════╗" -ForegroundColor Yellow
    Write-Host " ║ ⚠ wiqd installed — plugin cancelled  ║" -ForegroundColor Yellow
    Write-Host " ╚══════════════════════════════════════╝" -ForegroundColor Yellow
    Write-Host ""

    Write-Host " ⚠  wiqd plugin install was cancelled by the user." -ForegroundColor Yellow
    Write-Host ""

    Write-WiqdQuickstart
} elseif ($installSuccess -and $script:PluginInstallFailed) {
    # The wiqd CLI installed and is fully usable — a failed plugin step is a
    # partial, not a fatal, outcome. Say so honestly instead of the full-success
    # banner, and repeat the per-host retry hint here (in the FINAL summary),
    # not only at the point of failure a screen-full of output ago.
    Write-Host " ╔══════════════════════════════════════╗" -ForegroundColor Yellow
    Write-Host " ║ ⚠ wiqd installed — plugin incomplete ║" -ForegroundColor Yellow
    Write-Host " ╚══════════════════════════════════════╝" -ForegroundColor Yellow
    Write-Host ""

    Write-Host " WIQD CLI installed; plugin setup incomplete for: $($script:FailedPluginHosts -join ', ')." -ForegroundColor Yellow
    Write-Host " Follow the recovery steps above, then rerun this installer." -ForegroundColor Gray
    Write-Host ""

    Write-WiqdQuickstart
} elseif ($installSuccess -and $script:VSCodeInstallFailed) {
    Write-Warn "WIQD CLI installed; VS Code extension setup incomplete."
    Write-Hint "Follow the recovery steps above, then rerun this installer."
    Write-WiqdQuickstart
} else {
    Write-Host " ╔══════════════════════════════════════╗" -ForegroundColor Yellow
    Write-Host " ║  ⚠  wiqd installed — restart shell   ║" -ForegroundColor Yellow
    Write-Host " ╚══════════════════════════════════════╝" -ForegroundColor Yellow
    Write-Host ""
    Write-Host " Close and reopen your terminal, then run:" -ForegroundColor White
    Write-Host "   wiqd --version" -ForegroundColor Cyan
    if ($eulaChoice -eq 'accepted') {
        Write-Host ""
        Write-Host " Note: you accepted the EULA during install but wiqd is not yet on PATH." -ForegroundColor Gray
        Write-Host " After restarting, run: wiqd eula accept wiqd" -ForegroundColor Gray
    }
    Write-Host ""
}
if ($script:PluginInstallCancelled) {
    return 130
}

if (-not $installSuccess) {
    return 1
}
if ($script:PluginInstallFailed) {
    Write-Warn "Setup warning: plugin"
}
if ($script:PluginInstallFailed -or $script:VSCodeInstallFailed) {
    if ($script:UpdateEulaStdio -and $eulaNotSaved) { return 12 }
    return 3
}

if ($script:UpdateEulaStdio -and $eulaNotSaved) { return 11 }
return 0
}

# Single terminal call site. Invoke-WiqdInstall returns its result code instead
# of calling exit, because under the `iex "& { $(irm ...) }"` one-liner an `exit` inside the
# block terminates the caller's interactive session. Record the code in $global:LASTEXITCODE
# (observable by scripted/CI callers in the surviving shell) and only truly `exit` when this
# is a real on-disk invocation (pwsh -File / CI / wiqd update), where exit sets the child
# process code without touching any interactive host.
try {
    # PowerShell returns EVERYTHING left on the success pipeline, not just the `return N`
    # value. Any stray uncaptured output inside Invoke-WiqdInstall's body would make the
    # result an array and corrupt the exit code, so collect the pipeline and take the last
    # element — `return N` is terminal, so the result code is always last — then coerce.
    $__out = @(Invoke-WiqdInstall)
} catch {
    # An unexpected terminating error still must not skip the exit-code contract; map it to
    # the documented user/upstream-error code and surface the message.
    Write-Host $_.Exception.Message -ForegroundColor Red
    $__out = @(1)
}
$__wiqdInstallResult = 0
if ($__out.Count -gt 0) {
    $__last = $__out[-1]
    if ($__last -is [int]) { $__wiqdInstallResult = $__last }
    elseif ($__last -is [string] -and $__last -match '^\d+$') { $__wiqdInstallResult = [int]$__last }
}
$global:LASTEXITCODE = $__wiqdInstallResult
# `exit` in the `iex "& { $(irm ...) }"` one-liner terminates the caller's interactive host.
# Only call exit for a real on-disk invocation (pwsh -File / CI / wiqd update), detected by a
# populated $PSCommandPath; otherwise leave $LASTEXITCODE set and fall off the end.
if (-not [string]::IsNullOrEmpty($PSCommandPath)) { exit $__wiqdInstallResult }
