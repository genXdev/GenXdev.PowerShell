###############################################################################
<#
.SYNOPSIS
Converts text to speech using the Fish Audio text-to-speech API.

.DESCRIPTION
Uses the Fish Audio neural text-to-speech API to convert text to speech with
natural-sounding voices. Requires a Fish Audio API key. Create one at
https://fish.audio/app/api-keys and store it with Set-TextToSpeechApiKey, or
set the FISH_API_KEY environment variable.

Use Get-TextToSpeechVoice to find a voice model id, and
Set-TextToSpeechVoice to store a default voice. When no voice is specified
or stored, the Fish Audio default voice is used.

Synthesized audio is cached under
%LOCALAPPDATA%\GenXdev.PowerShell\TextToSpeechCache for fast repeated
playback. Use -NoCache to bypass the cache. Clear it with
Clear-TextToSpeechCache.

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
The text to be spoken. Accepts single string or array of strings. Each line
will be processed sequentially for speech synthesis.

.PARAMETER VoiceId
The Fish Audio voice model id to use, as returned by Get-TextToSpeechVoice.
When omitted, the stored default voice is used, or the Fish Audio default
voice when no default is stored.

.PARAMETER Model
The Fish Audio TTS model to use, e.g. 's2.1-pro-free' (the default) or
's2.1-pro'.

.PARAMETER Rate
The speech rate as a relative percentage (e.g. "+0%", "-20%", "+50%").
Positive values speed up speech, negative values slow it down. The value is
converted to a Fish Audio speed between 0.5 and 2.0.

.PARAMETER Volume
The volume level as a relative percentage (e.g. "+0%", "-25%", "+100%").
Positive values increase volume, negative values decrease it. When omitted,
speech plays at full scale (a +9 dB gain, because Fish Audio's natural
output is quiet); the relative percentage is applied on top of that level.

.PARAMETER AudioDevice
The audio output device to speak on, matched with wildcards against the
render device names (e.g. "*USB*" or "*Voicemeeter In 1*"). When it is not
specified, or when nothing matches, the standard output device is used.

.PARAMETER ApiKey
The Fish Audio API key. When omitted, the FISH_API_KEY environment variable,
FISH_AUDIO_API_KEY environment variable, or the stored preference is used.

.PARAMETER NoCache
Bypasses the synthesized-audio cache for this invocation.

.PARAMETER PassThru
When specified, outputs the text being spoken to the pipeline, allowing for
text processing while speaking.

.PARAMETER Wait
When specified, waits for speech to complete before continuing execution.
Useful for synchronous operations.

.PARAMETER Force
Interrupts any currently playing or queued speech, speaks the given text
immediately (blocking), and then resumes the interrupted speech queue.
This implies synchronous behavior regardless of the -Wait parameter.

.PARAMETER SessionOnly
Use alternative settings stored in session for preferences.

.EXAMPLE
Start-TextToSpeech -Lines "Hello World" -VoiceId "en-us-voice-id" -Wait

.EXAMPLE
"Hello World" | say

.EXAMPLE
say "Hello World" -Rate "+50%" -Volume "-10%"

.EXAMPLE
say "Alert!" -Force
<# Interrupts any ongoing speech to immediately speak "Alert!",
   then continues with the interrupted speech afterwards. #>
#>
function Start-TextToSpeech {

    [CmdletBinding(SupportsShouldProcess = $true)]
    [Alias('say')]
    param(
        ########################################################################
        [Parameter(
            Mandatory = $true,
            Position = 0,
            ValueFromPipeline = $true,
            ValueFromRemainingArguments = $false,
            ParameterSetName = 'strings',
            HelpMessage = 'Text to be spoken'
        )]
        [AllowNull()]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]] $Lines,

        ########################################################################
        [Parameter(
            Mandatory = $false,
            Position = 1,
            HelpMessage = 'Fish Audio voice model id'
        )]
        [string] $VoiceId = $null,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Fish Audio TTS model, e.g. s2.1-pro-free'
        )]
        [string] $Model = $null,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Speech rate, e.g. "+0%", "-20%", "+50%"'
        )]
        [string] $Rate = $null,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Volume level, e.g. "+0%", "-25%", "+100%"'
        )]
        [string] $Volume = $null,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Audio output device name or wildcard pattern'
        )]
        [string] $AudioDevice,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Fish Audio API key'
        )]
        [string] $ApiKey,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Bypass the synthesized-audio cache'
        )]
        [switch] $NoCache,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Output the text being spoken to the pipeline'
        )]
        [Alias('pt')]
        [switch] $PassThru,

        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Wait for speech to complete before continuing'
        )]
        [switch] $Wait,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Interrupt current speech, speak now (blocking),' +
            ' then resume interrupted speech'
        )]
        [switch] $Force,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = ('Use alternative settings stored in session for ' +
                'preferences')
        )]
        [switch] $SessionOnly
        ########################################################################
    )

    begin {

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

        Microsoft.PowerShell.Utility\Write-Verbose (
            "Initializing text-to-speech with Model: $resolvedModel, " +
            "Voice: $resolvedVoiceId, Rate: $Rate, Volume: $Volume")

        $speech = [GenXdev.Helpers.Misc]::SpeechCustomized
        $speech.SetApiKey($resolvedApiKey)
        $speech.SetModel($resolvedModel)
        $speech.SetVoiceId($resolvedVoiceId)
        $speech.SetCacheEnabled(-not $NoCache)

        # Configure prosody; null values restore the defaults so that
        # settings do not carry over from a previous invocation
        $speech.SetRate($Rate)
        $speech.SetVolume($Volume)

        # reset to the standard output device before matching
        $speech.SetAudioDevice(-1)

        # select the audio output device, so the per-app output device
        # policy of Windows is bypassed for speech
        if (-not [string]::IsNullOrWhiteSpace($AudioDevice)) {

            $device = [GenXdev.Helpers.FishAudioSynthesizer]::
            GetInstalledAudioDevices() |
            Microsoft.PowerShell.Core\Where-Object {
                $PSItem.Name -like $AudioDevice
            } |
            Microsoft.PowerShell.Utility\Select-Object -First 1

            if ($device) {
                $speech.SetAudioDevice($device.Index)
                Microsoft.PowerShell.Utility\Write-Verbose (
                    "Selected audio device: $($device.Name)")
            }
            else {
                Microsoft.PowerShell.Utility\Write-Warning (
                    "No audio device matches '${AudioDevice}', using the " +
                    'standard output device.')
            }
        }
    }

    process {

        @($Lines) | Microsoft.PowerShell.Core\Where-Object {
            # Filter out $null and whitespace-only lines
            $null -ne $PSItem -and '' -ne "$PSItem".Trim()
        } | Microsoft.PowerShell.Core\ForEach-Object {

            $text = $PSItem

            if ($text -isnot [string]) { $text = "$text" }

            try {
                if ($PassThru) { $text }

                $text = $text.Replace("`r", ' ').Replace("`n", ' ').
                Replace("`t", ' ')
                Microsoft.PowerShell.Utility\Write-Verbose (
                    "Processing text: $text")

                if ($PSCmdlet.ShouldProcess($text, 'Speak')) {
                    if ($Force) {
                        $null = [GenXdev.Helpers.Misc]::SpeechCustomized.
                        InterruptAndSpeak($text)
                    }
                    elseif ($Wait) {
                        $null = [GenXdev.Helpers.Misc]::SpeechCustomized.
                        Speak($text)
                    }
                    else {
                        $null = [GenXdev.Helpers.Misc]::SpeechCustomized.
                        SpeakAsyncQueued($text)
                    }
                }
            }
            catch {
                Microsoft.PowerShell.Utility\Write-Error (
                    "Speech synthesis failed: $($PSItem.Exception.Message)")
            }
        }
    }

    end {
    }
}
