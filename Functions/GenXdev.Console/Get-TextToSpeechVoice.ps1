###############################################################################
<#
.SYNOPSIS
Lists and searches Fish Audio voices for text-to-speech.

.DESCRIPTION
Queries the Fish Audio voice library and returns voice models that can be
used with Start-TextToSpeech -VoiceId. Results can be filtered by title,
language, tag and ownership. Results are always sorted by relevance, with
the best matches first.

Languages are validated against the GenXdev BCP 47 dictionary, so both
language names ('English', 'Dutch') and codes ('en', 'nl') are accepted.
The default is English; use -AnyLanguage to search all languages.

When no API key is configured, the cmdlet explains how to create and store
one at https://fish.audio/app/api-keys.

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

.PARAMETER Title
Filters voices by title text. This is the default positional parameter,
so Get-TextToSpeechVoice "Bart Simpson" searches titles.

.PARAMETER Id
Returns the voice model with this id. Takes precedence over the filter
parameters.

.PARAMETER Language
Filters voices by one or more languages, given as English names ('English',
'Dutch') or codes ('en', 'nl'). Default is 'en'. Use -AnyLanguage to
search all languages.

.PARAMETER AnyLanguage
Does not filter by language.

.PARAMETER Tag
Filters voices by one or more tags, e.g. 'narration'.

.PARAMETER Mine
Returns only voices owned by your Fish Audio account.

.PARAMETER PageSize
Number of results per page, from 1 to 100. Default is 20.

.PARAMETER PageNumber
Page number to return, starting at 1.

.PARAMETER ApiKey
The Fish Audio API key. When omitted, the FISH_API_KEY environment variable,
FISH_AUDIO_API_KEY environment variable, or the stored preference is used.

.PARAMETER SessionOnly
Use alternative settings stored in session for preferences.

.EXAMPLE
Get-TextToSpeechVoice "Bart Simpson"

Searches English voice titles for 'Bart Simpson'.

.EXAMPLE
Get-TextToSpeechVoice -Language Dutch

Lists Dutch voices.

.EXAMPLE
Get-TextToSpeechVoice -AnyLanguage -Title 'Friendly' |
Set-TextToSpeechVoice -Preview

Searches all languages and previews the first selected voice.

.EXAMPLE
Get-TextToSpeechVoice -Id 'abc123'

Returns one voice model by id.
#>
function Get-TextToSpeechVoice {

    [CmdletBinding()]
    [Alias("findvoice")]
    [OutputType([GenXdev.Helpers.TextToSpeechVoiceInfo])]
    param(
        ########################################################################
        [Parameter(
            Mandatory = $false,
            Position = 0,
            HelpMessage = 'Filter by title text'
        )]
        [string] $Title,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            ValueFromPipelineByPropertyName = $true,
            HelpMessage = 'Voice model id'
        )]
        [string] $Id,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Filter by language name or code, e.g. English ' +
            'or en'
        )]
        [string[]] $Language = @('en'),
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Do not filter by language'
        )]
        [switch] $AnyLanguage,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Filter by tag, e.g. narration'
        )]
        [string[]] $Tag,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Only return voices owned by your account'
        )]
        [switch] $Mine,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Number of results per page, 1 to 100'
        )]
        [ValidateRange(1, 100)]
        [int] $PageSize = 20,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Page number, starting at 1'
        )]
        [ValidateRange(1, [int]::MaxValue)]
        [int] $PageNumber = 1,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Fish Audio API key'
        )]
        [string] $ApiKey,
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

        $resolvedApiKey = [GenXdev.Helpers.TextToSpeechSettings]::
        ResolveApiKey(
            $ApiKey,
            (GenXdev\Get-GenXdevPreference `
                -Name ([GenXdev.Helpers.TextToSpeechSettings]::
                    ApiKeyPreferenceName) `
                -SessionOnly:$SessionOnly)
        )

    }

    process {

        if (-not [string]::IsNullOrWhiteSpace($Id)) {

            [GenXdev.Helpers.TextToSpeechVoiceCatalog]::GetById(
                $resolvedApiKey,
                $Id,
                [System.Threading.CancellationToken]::None)
            return
        }

        if ($AnyLanguage) {
            $resolvedLanguages = $null
        }
        else {
            $languageDictionary = GenXdev\Get-BCP47LanguageDictionary
            $resolvedLanguages = [GenXdev.Helpers.TextToSpeechSettings]::
            ResolveLanguageCodes($Language, $languageDictionary)
        }

        [GenXdev.Helpers.TextToSpeechVoiceCatalog]::List(
            $resolvedApiKey,
            $Title,
            $resolvedLanguages,
            $Tag,
            $Mine.IsPresent,
            $PageSize,
            $PageNumber,
            [System.Threading.CancellationToken]::None)
    }

    end {
    }
}
