###############################################################################
<#
.SYNOPSIS
Stores the default Fish Audio voice used by Start-TextToSpeech.

.DESCRIPTION
Persists a Fish Audio voice model id as the default voice for
Start-TextToSpeech. Use Get-TextToSpeechVoice to find a voice id. The
selected voice can be previewed immediately with -Preview, and the stored
default can be removed with -Clear.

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

.PARAMETER Id
The Fish Audio voice model id to store as the default.

.PARAMETER Preview
Speaks a short sample with the selected voice after storing it.

.PARAMETER PreviewText
Text to speak when -Preview is used.

.PARAMETER Clear
Removes the stored default voice. Start-TextToSpeech then uses the Fish
Audio default voice.

.PARAMETER SessionOnly
Use alternative settings stored in session for preferences.

.EXAMPLE
Get-TextToSpeechVoice -Language nl | Set-TextToSpeechVoice -Preview

Stores the first Dutch voice as the default and previews it.

.EXAMPLE
Set-TextToSpeechVoice -Id 'abc123' -Preview -PreviewText 'Hello there'

Stores a voice and previews it with custom text.

.EXAMPLE
Set-TextToSpeechVoice -Clear

Removes the stored default voice.
#>
function Set-TextToSpeechVoice {

    [CmdletBinding(
        SupportsShouldProcess = $true,
        DefaultParameterSetName = 'set'
    )]
    [Alias("setvoice")]
    param(
        ########################################################################
        [Parameter(
            Mandatory = $true,
            Position = 0,
            ValueFromPipelineByPropertyName = $true,
            ParameterSetName = 'set',
            HelpMessage = 'Fish Audio voice model id'
        )]
        [string] $Id,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            ParameterSetName = 'set',
            HelpMessage = 'Speak a sample with the selected voice'
        )]
        [switch] $Preview,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            ParameterSetName = 'set',
            HelpMessage = 'Text to speak when previewing'
        )]
        [string] $PreviewText = 'Hello, this is the selected voice.',
        ########################################################################
        [Parameter(
            Mandatory = $true,
            ParameterSetName = 'clear',
            HelpMessage = 'Remove the stored default voice'
        )]
        [switch] $Clear,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Use alternative settings stored in session for ' +
            'preferences'
        )]
        [switch] $SessionOnly
        ########################################################################
    )

    process {

        $preferenceName = [GenXdev.Helpers.TextToSpeechSettings]::
        VoiceIdPreferenceName

        if ($PSCmdlet.ParameterSetName -eq 'clear') {

            if ($PSCmdlet.ShouldProcess(
                'the stored default text-to-speech voice', 'Clear')) {

                $null = GenXdev\Remove-GenXdevPreference `
                    -Name $preferenceName `
                    -SessionOnly:$SessionOnly
            }

            return
        }

        if ($PSCmdlet.ShouldProcess(
            "voice '$Id'", 'Store as default')) {

            $null = GenXdev\Set-GenXdevPreference `
                -Name $preferenceName `
                -Value $Id `
                -SessionOnly:$SessionOnly
        }

        if ($Preview) {
            GenXdev\Start-TextToSpeech $PreviewText `
                -VoiceId $Id `
                -SessionOnly:$SessionOnly
        }
    }

    end {
    }
}
