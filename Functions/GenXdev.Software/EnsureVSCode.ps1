###############################################################################
<#
.SYNOPSIS
Installs and configures Visual Studio Code with recommended extensions.

.DESCRIPTION
Checks if Visual Studio Code is installed and if not, installs it using WinGet.
Configures user settings, keybindings, and installs recommended extensions from
the workspace configuration. Also sets up PSGallery as a trusted repository and
configures specific extension settings.

.LICENSE
Copyright (C) 2026 René Vaessen / GenXdev

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <https://www.gnu.org/licenses/gpl-3.0.txt>.

.EXAMPLE
EnsureVSCode
#>
function EnsureVSCode {

    [CmdletBinding()]
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseSingularNouns', '')]
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidGlobalVars', '')]
    param(
        ###############################################################################

        [switch] $Force,

        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = ('Automatically consent to VSCode and extension ' +
                'installation and set persistent flag.')
        )]
        [switch] $AutoConsent,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = ('Automatically consent to third-party software ' +
                'installation and set persistent flag for all packages.')
        )]
        [switch] $AutoConsentAllPackages,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = ('Only auto consent during session')
        )]
        [switch]$SessionOnly,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = ('Skip PowerShell module development setup in the profile ' +
                'folder and MCP token setup; still ensure Visual Studio Code is installed ' +
                'and keyboard shortcuts are configured.')
        )]
        [switch]$SkipPSModuleDev
        ###############################################################################
    )

    begin {

        # ensure copilot keyboard shortcut is configured
        $ensureParams = GenXdev\Copy-IdenticalParamValues `
            -BoundParameters $PSBoundParameters `
            -FunctionName 'GenXdev\EnsureCopilotKeyboardShortCut'
        $null = GenXdev\EnsureCopilotKeyboardShortCut @ensureParams

        # determine whether Visual Studio Code or VS Code Insiders is available
        # through a standard installation path or its command line wrapper
        function Test-VSCodeAvailable {

            $installCandidates = @(
                (Microsoft.PowerShell.Management\Join-Path `
                    $env:LOCALAPPDATA 'Programs\Microsoft VS Code\Code.exe'),
                (Microsoft.PowerShell.Management\Join-Path `
                    $env:ProgramFiles 'Microsoft VS Code\Code.exe'),
                (Microsoft.PowerShell.Management\Join-Path `
                    $env:LOCALAPPDATA `
                    'Programs\Microsoft VS Code Insiders\Code - Insiders.exe'),
                (Microsoft.PowerShell.Management\Join-Path `
                    $env:ProgramFiles `
                    'Microsoft VS Code Insiders\Code - Insiders.exe')
            )

            foreach ($candidate in $installCandidates) {

                if ([IO.File]::Exists($candidate)) { return $true }
            }

            foreach ($commandName in @('code', 'code-insiders')) {

                if (Microsoft.PowerShell.Core\Get-Command $commandName `
                        -ErrorAction SilentlyContinue) { return $true }
            }

            return $false
        }

        # add installed VS Code command line wrappers to the user and process PATH
        function Add-VSCodeBinToPath {

            $binCandidates = @(
                (Microsoft.PowerShell.Management\Join-Path `
                    $env:ProgramFiles 'Microsoft VS Code Insiders\bin'),
                (Microsoft.PowerShell.Management\Join-Path `
                    $env:LOCALAPPDATA 'Programs\Microsoft VS Code Insiders\bin'),
                (Microsoft.PowerShell.Management\Join-Path `
                    $env:ProgramFiles 'Microsoft VS Code\bin'),
                (Microsoft.PowerShell.Management\Join-Path `
                    $env:LOCALAPPDATA 'Programs\Microsoft VS Code\bin')
            )

            $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
            $userParts = @($userPath -split ';' |
                Microsoft.PowerShell.Core\Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            $processPath = [Environment]::GetEnvironmentVariable('Path', 'Process')
            $processParts = @($processPath -split ';' |
                Microsoft.PowerShell.Core\Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            $userPathChanged = $false
            $processPathChanged = $false

            foreach ($binPath in $binCandidates) {

                if (-not [IO.Directory]::Exists($binPath)) { continue }

                $normalized = $binPath.TrimEnd('\')

                if (-not ($userParts | Microsoft.PowerShell.Core\Where-Object { $_.TrimEnd('\') -ieq $normalized })) {

                    $userParts += $normalized
                    $userPathChanged = $true
                }

                if (-not ($processParts | Microsoft.PowerShell.Core\Where-Object { $_.TrimEnd('\') -ieq $normalized })) {

                    $processParts = @($normalized) + $processParts
                    $processPathChanged = $true
                }
            }

            if ($userPathChanged) {

                [Environment]::SetEnvironmentVariable(
                    'Path', ($userParts -join ';'), 'User')
            }

            if ($processPathChanged) {

                [Environment]::SetEnvironmentVariable(
                    'Path', ($processParts -join ';'), 'Process')
            }
        }

        # determine whether Visual Studio Code is actually installed; never infer
        # it from the executable hosting the console session
        $vSCodeMissing = -not (Test-VSCodeAvailable)

        Microsoft.PowerShell.Utility\Write-Verbose `
        ("VSCode installation check: $($vSCodeMissing ? 'Missing' : 'Found')")
    }

    process {

        if (-not $SkipPSModuleDev) {

            # ensure the MCP server authentication token is stored in the DPAPI
            # protected file, which does not leak it into child process environments
            try {

                Microsoft.PowerShell.Utility\Write-Verbose "Checking MCP server authentication token..."

                $protectedToken = GenXdev\Get-GenXdevMCPToken -ProtectedFileOnly

                $tokenWasGenerated = $false

                if ([string]::IsNullOrEmpty($protectedToken)) {

                    Microsoft.PowerShell.Utility\Write-Host `
                        "Generating secure MCP server authentication token..." `
                        -ForegroundColor Yellow

                    # generate and store the token without prompting
                    $protectedToken = GenXdev\New-GenXdevMCPToken `
                        -SetProtectedFile `
                        -Force

                    $tokenWasGenerated = $true

                    Microsoft.PowerShell.Utility\Write-Host `
                        "MCP server authentication token generated and protected." `
                        -ForegroundColor Green
                }
                else {

                    Microsoft.PowerShell.Utility\Write-Verbose "MCP server authentication token already configured."
                }

                # a token still held in the environment variable leaks into every child
                # process, so drop it now that the protected file carries the token
                $environmentToken = [System.Environment]::GetEnvironmentVariable(
                    'GENXDEV_MCP_TOKEN', 'User')

                if (-not [string]::IsNullOrEmpty($environmentToken)) {

                    [System.Environment]::SetEnvironmentVariable(
                        'GENXDEV_MCP_TOKEN', $null, 'User')

                    Microsoft.PowerShell.Management\Remove-Item -Path 'Env:\GENXDEV_MCP_TOKEN' `
                        -ErrorAction SilentlyContinue

                    Microsoft.PowerShell.Utility\Write-Verbose 'Removed the GENXDEV_MCP_TOKEN environment variable.'
                }

                # the token has to be pasted once into the VS Code prompt, so hand it over
                if ($tokenWasGenerated) {

                    Microsoft.PowerShell.Management\Set-Clipboard -Value $protectedToken

                    Microsoft.PowerShell.Utility\Write-Host `
                        ("The token is on your clipboard: paste it once when VS Code " +
                        "asks for the GenXdev MCP server token, then restart VS Code.") `
                        -ForegroundColor Yellow
                }
            }
            catch {

                Microsoft.PowerShell.Utility\Write-Warning `
                ("Failed to generate MCP server token: " +
                    "$($_.Exception.Message)")
            }
        }

        if ($vSCodeMissing -or $Force) {

            # verify administrative privileges are available
            if (-not (GenXdev\CurrentUserHasElevatedRights)) {

                $json = GenXdev\Copy-IdenticalParamValues `
                    -BoundParameters $PSBoundParameters `
                    -FunctionName "GenXdev\EnsureVSCode" |
                    Microsoft.PowerShell.Utility\ConvertTo-Json -Compress

                GenXdev\Invoke-CommandElevated ([ScriptBlock]::Create(@"

            `$params = '$json' | ConvertFrom-Json -AsHashTable
            GenXdev\EnsureVSCode @params
"@)) -JobDescription 'Installing Visual Studio Code';

                # refresh search paths after installation
                GenXdev\Initialize-SearchPaths

                # verify VSCode was installed successfully
                if (-not (Test-VSCodeAvailable)) {

                    throw 'Visual Studio Code installation verification failed — neither a VS Code executable nor the code/code-insiders command was found after installation.'
                }

                Add-VSCodeBinToPath
                return;
            }

            Microsoft.PowerShell.Utility\Write-Verbose `
                'Installing Visual Studio Code...'

            # check installation consent before proceeding
            $consent = GenXdev\Confirm-InstallationConsent `
                -ApplicationName 'Visual Studio Code Insiders' `
                -Source 'Winget' `
                -Description 'Code editor and development environment for PowerShell module development' `
                -Publisher 'Microsoft' `
                -AutoConsent:$AutoConsent `
                -AutoConsentAllPackages:$AutoConsentAllPackages

            if (-not $consent) {
                Microsoft.PowerShell.Utility\Write-Warning `
                    'Visual Studio Code installation cancelled by user.'
                return
            }

            # install visual studio code insiders using winget
            Microsoft.WinGet.Client\Install-WinGetPackage `
                -Id 'Microsoft.VisualStudioCode.Insiders' `
                -Mode Silent `
                -Force `
                -Scope SystemOrUnknown

            # refresh search paths after installation
            GenXdev\Initialize-SearchPaths

            # verify VSCode was installed successfully
            if (-not (Test-VSCodeAvailable)) {

                throw 'Visual Studio Code installation verification failed — neither a VS Code executable nor the code/code-insiders command was found after installation.'
            }

            if (-not $SkipPSModuleDev) {

                # copy asset files to workspace
                $sourcePath = GenXdev\Expand-Path `
                    "$($MyInvocation.MyCommand.Module.ModuleBase)\Assets\"

                $targetPath = GenXdev\Expand-Path `
                    "$($MyInvocation.MyCommand.Module.ModuleBase)\..\..\..\"

                # process each asset file in source directory
                GenXdev\Find-Item "$sourcePath\*" `
                    -RelativeBasePath $sourcePath |
                    Microsoft.PowerShell.Core\ForEach-Object {

                        # build source and target file paths
                        $sourceFile = GenXdev\Expand-Path `
                            "$sourcePath\$PSItem"

                        $targetFile = GenXdev\Expand-Path `
                        ("$targetPath\$PSItem".Replace('.asset.txt', '')) `
                            -CreateDirectory

                        # determine if file should be overwritten
                        $doOverwrite = ($targetFile -like "\.vscode\tasks.json") -and `
                        (Microsoft.PowerShell.Management\Test-Path `
                                -LiteralPath $targetFile) -and `
                        ([IO.File]::ReadAllText($targetFile) -like `
                                "*-DebugFailedTests*")

                        # skip if target file exists and overwrite is not needed
                        if ([IO.File]::Exists($targetFile) -and (-not $doOverwrite)) {

                            return
                        }

                        # copy asset file to target location
                        Microsoft.PowerShell.Management\Copy-Item `
                            -LiteralPath $sourceFile `
                            -Destination $targetFile
                    }
            }
        }

        Add-VSCodeBinToPath
    }

    end {

    }
}
###############################################################################