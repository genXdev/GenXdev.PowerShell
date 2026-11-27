###############################################################################
<#
.SYNOPSIS
Stores the Fish Audio API key used for text-to-speech.

.DESCRIPTION
Stores the Fish Audio API key in the GenXdev preferences store or, with
-SessionOnly, in the current session. The key is validated with one API
call before it is stored unless -SkipValidation is specified.

Create an API key at https://fish.audio/app/api-keys. A free tier is
available. The key can also be supplied through the FISH_API_KEY or
FISH_AUDIO_API_KEY environment variables.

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

.PARAMETER ApiKey
The Fish Audio API key to store.

.PARAMETER SessionOnly
Stores the key only in the current session. It is not persisted.

.PARAMETER SkipValidation
Skips the validation call. Useful when the network is unavailable.

.EXAMPLE
Set-TextToSpeechApiKey -ApiKey 'your-key'

Validates and stores the API key persistently.

.EXAMPLE
Set-TextToSpeechApiKey -ApiKey 'your-key' -SessionOnly

Stores the API key for the current session only.
#>
function Set-TextToSpeechApiKey {

    [CmdletBinding(SupportsShouldProcess = $true)]
    param(
        ########################################################################
        [Parameter(
            Mandatory = $true,
            Position = 0,
            HelpMessage = 'Fish Audio API key from ' +
            'https://fish.audio/app/api-keys'
        )]
        [ValidateNotNullOrEmpty()]
        [string] $ApiKey,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Store the key only in the current session'
        )]
        [switch] $SessionOnly,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Skip the API validation call'
        )]
        [switch] $SkipValidation
        ########################################################################
    )

    process {

        if (-not $SkipValidation) {

            try {
                $null = [GenXdev.Helpers.TextToSpeechVoiceCatalog]::List(
                    $ApiKey,
                    $null,
                    $null,
                    $null,
                    $true,
                    1,
                    1,
                    [System.Threading.CancellationToken]::None)
            }
            catch {
                throw ('Fish Audio rejected the API key: ' +
                    $PSItem.Exception.Message)
            }
        }

        if ($PSCmdlet.ShouldProcess(
            'the Fish Audio API key', 'Store')) {

            $null = GenXdev\Set-GenXdevPreference `
                -Name ([GenXdev.Helpers.TextToSpeechSettings]::
                    ApiKeyPreferenceName) `
                -Value $ApiKey `
                -SessionOnly:$SessionOnly
        }
    }

    end {
    }
}
