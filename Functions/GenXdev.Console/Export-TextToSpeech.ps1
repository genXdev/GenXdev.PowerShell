###############################################################################
<#
.SYNOPSIS
Exports text as a spoken audio file using Fish Audio.

.DESCRIPTION
Synthesizes text with the Fish Audio API and writes it to a .wav or .mp3
file without playing it. The output format is taken from the file extension.

The same API key, voice and cache settings as Start-TextToSpeech are used.
Create an API key at https://fish.audio/app/api-keys and store it with
Set-TextToSpeechApiKey. Use Get-TextToSpeechVoice to find a voice model id.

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

.PARAMETER Lines
The text to synthesize. Multiple lines are joined into one audio file.

.PARAMETER Path
The output file path. The extension must be .mp3 or .wav.

.PARAMETER VoiceId
The Fish Audio voice model id to use, as returned by Get-TextToSpeechVoice.
When omitted, the stored default voice is used, or the Fish Audio default
voice when no default is stored.

.PARAMETER Model
The Fish Audio TTS model to use, e.g. 's2.1-pro-free' (the default) or
's2.1-pro'.

.PARAMETER Rate
The speech rate as a relative percentage (e.g. "+0%", "-20%", "+50%").

.PARAMETER Volume
The volume level as a relative percentage (e.g. "+0%", "-25%", "+100%").
When omitted, the file is written at full scale (a +9 dB gain); the relative
percentage is applied on top of that level.

.PARAMETER ApiKey
The Fish Audio API key. When omitted, the FISH_API_KEY environment variable,
FISH_AUDIO_API_KEY environment variable, or the stored preference is used.

.PARAMETER Force
Overwrites the output file when it already exists.

.PARAMETER NoCache
Bypasses the synthesized-audio cache for this invocation.

.PARAMETER PassThru
Returns the written file as a FileInfo object.

.PARAMETER SessionOnly
Use alternative settings stored in session for preferences.

.EXAMPLE
Export-TextToSpeech 'Hello world' .\hello.mp3

Writes an MP3 file with the default voice.

.EXAMPLE
'Line one', 'Line two' | Export-TextToSpeech -Path .\speech.wav -VoiceId 'abc123'

Writes both lines to one WAV file using the given voice.

.EXAMPLE
Export-TextToSpeech 'Welcome' .\welcome.mp3 -Force -PassThru

Overwrites an existing file and returns it.
#>
function Export-TextToSpeech {

    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([System.IO.FileInfo])]
    param(
        ########################################################################
        [Parameter(
            Mandatory = $true,
            Position = 0,
            ValueFromPipeline = $true,
            ValueFromRemainingArguments = $false,
            HelpMessage = 'Text to synthesize'
        )]
        [AllowNull()]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]] $Lines,
        ########################################################################
        [Parameter(
            Mandatory = $true,
            Position = 1,
            HelpMessage = 'Output file path (.mp3 or .wav)'
        )]
        [ValidateNotNullOrEmpty()]
        [string] $Path,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Fish Audio voice model id'
        )]
        [string] $VoiceId,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Fish Audio TTS model, e.g. s2.1-pro-free'
        )]
        [string] $Model,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Speech rate, e.g. "+0%", "-20%", "+50%"'
        )]
        [string] $Rate,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Volume level, e.g. "+0%", "-25%", "+100%"'
        )]
        [string] $Volume,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Fish Audio API key'
        )]
        [string] $ApiKey,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Overwrite the output file when it exists'
        )]
        [switch] $Force,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Bypass the synthesized-audio cache'
        )]
        [switch] $NoCache,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Return the written file'
        )]
        [switch] $PassThru,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Use alternative settings stored in session for ' +
            'preferences'
        )]
        [switch] $SessionOnly
        ########################################################################
    )

    begin {

        $fullPath = $ExecutionContext.SessionState.Path.
            GetUnresolvedProviderPathFromPSPath($Path)

        $extension = [IO.Path]::GetExtension(
            $fullPath).ToLowerInvariant()

        if ($extension -notin @('.mp3', '.wav')) {
            throw ("Output path '$Path' must have a .mp3 or .wav " +
                'extension.')
        }

        $parentPath = [IO.Path]::GetDirectoryName($fullPath)
        if (-not [IO.Directory]::Exists($parentPath)) {
            throw "Output directory '$parentPath' does not exist."
        }

        if ([IO.File]::Exists($fullPath) -and -not $Force) {
            throw ("Output file '$fullPath' already exists. " +
                'Use -Force to overwrite it.')
        }

        $resolvedApiKey = [GenXdev.Helpers.TextToSpeechSettings]::
        ResolveApiKey(
            $ApiKey,
            (GenXdev\Get-GenXdevPreference `
                -Name ([GenXdev.Helpers.TextToSpeechSettings]::
                    ApiKeyPreferenceName) `
                -SessionOnly:$SessionOnly)
        )

        $resolvedVoiceId = $VoiceId
        if ([string]::IsNullOrWhiteSpace($resolvedVoiceId)) {
            $resolvedVoiceId = GenXdev\Get-GenXdevPreference `
                -Name ([GenXdev.Helpers.TextToSpeechSettings]::
                    VoiceIdPreferenceName) `
                -SessionOnly:$SessionOnly
        }

        $resolvedModel = $Model
        if ([string]::IsNullOrWhiteSpace($resolvedModel)) {
            $resolvedModel = [GenXdev.Helpers.TextToSpeechSettings]::
            DefaultModel
        }

        $textParts = [System.Collections.Generic.List[string]]::new()
    }

    process {

        foreach ($line in @($Lines)) {
            if ($null -ne $line -and '' -ne "$line".Trim()) {
                $textParts.Add("$line".Trim())
            }
        }
    }

    end {

        if ($textParts.Count -eq 0) {
            throw 'No text to synthesize.'
        }

        $text = $textParts -join "`n"

        if ($PSCmdlet.ShouldProcess($fullPath, 'Export speech')) {

            [GenXdev.Helpers.FishAudioSynthesizer]::SynthesizeToFile(
                $resolvedApiKey,
                $resolvedModel,
                $resolvedVoiceId,
                $Rate,
                $Volume,
                $extension.TrimStart('.'),
                $text,
                $fullPath,
                (-not $NoCache))

            if ($PassThru) {
                Microsoft.PowerShell.Management\Get-Item -LiteralPath $fullPath
            }
        }
    }
}
