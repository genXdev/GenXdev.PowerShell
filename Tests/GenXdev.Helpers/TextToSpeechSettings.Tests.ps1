###############################################################################
# Part of PowerShell module : GenXdev.Helpers
# Original cmdlet filename  : TextToSpeechSettings.Tests.ps1
# Original author           : René Vaessen / GenXdev
# Version                   : 3.47.0
###############################################################################

Pester\Describe 'TextToSpeechSettings' {

    Pester\BeforeEach {

        $script:originalFishKey = $env:FISH_API_KEY
        $script:originalFishAudioKey = $env:FISH_AUDIO_API_KEY

        $env:FISH_API_KEY = $null
        $env:FISH_AUDIO_API_KEY = $null
    }

    Pester\AfterEach {

        $env:FISH_API_KEY = $script:originalFishKey
        $env:FISH_AUDIO_API_KEY = $script:originalFishAudioKey
    }

    Pester\It 'converts rate percentages to speed' {

        [GenXdev.Helpers.TextToSpeechSettings]::ToSpeed('+50%') |
            Pester\Should -Be 1.5
        [GenXdev.Helpers.TextToSpeechSettings]::ToSpeed('50%') |
            Pester\Should -Be 1.5
        [GenXdev.Helpers.TextToSpeechSettings]::ToSpeed('-50%') |
            Pester\Should -Be 0.5
        [GenXdev.Helpers.TextToSpeechSettings]::ToSpeed('+500%') |
            Pester\Should -Be 2.0
        [GenXdev.Helpers.TextToSpeechSettings]::ToSpeed($null) |
            Pester\Should -BeNullOrEmpty
    }

    Pester\It 'converts volume percentages to decibels' {

        [GenXdev.Helpers.TextToSpeechSettings]::ToVolumeDb('+0%') |
            Pester\Should -Be 0
        [GenXdev.Helpers.TextToSpeechSettings]::ToVolumeDb('-50%') |
            Pester\Should -BeApproximately (-6.0206) 0.01
        [GenXdev.Helpers.TextToSpeechSettings]::ToVolumeDb($null) |
            Pester\Should -BeNullOrEmpty
    }

    Pester\It 'defaults volume to full scale' {

        [GenXdev.Helpers.TextToSpeechSettings]::ResolveVolumeDb($null) |
            Pester\Should -Be 9
        [GenXdev.Helpers.TextToSpeechSettings]::ResolveVolumeDb('+0%') |
            Pester\Should -Be 9
    }

    Pester\It 'applies relative volume on top of full scale' {

        [GenXdev.Helpers.TextToSpeechSettings]::ResolveVolumeDb('-20%') |
            Pester\Should -BeApproximately (7.06) 0.01
        [GenXdev.Helpers.TextToSpeechSettings]::ResolveVolumeDb('+100%') |
            Pester\Should -BeApproximately (15.02) 0.01
    }

    Pester\It 'rejects malformed percentages' {

        { [GenXdev.Helpers.TextToSpeechSettings]::ToSpeed('loud') } |
            Pester\Should -Throw '*Invalid percentage value*'
    }

    Pester\It 'prefers the explicit API key over environment and preference' {

        $env:FISH_API_KEY = 'env-key'

        [GenXdev.Helpers.TextToSpeechSettings]::ResolveApiKey(
            'explicit-key', 'preference-key') |
            Pester\Should -Be 'explicit-key'
    }

    Pester\It 'falls back to FISH_API_KEY and then the preference' {

        $env:FISH_API_KEY = 'env-key'

        [GenXdev.Helpers.TextToSpeechSettings]::ResolveApiKey(
            $null, 'preference-key') |
            Pester\Should -Be 'env-key'

        $env:FISH_API_KEY = $null

        [GenXdev.Helpers.TextToSpeechSettings]::ResolveApiKey(
            $null, 'preference-key') |
            Pester\Should -Be 'preference-key'
    }

    Pester\It 'throws an instructive error when no API key exists' {

        { [GenXdev.Helpers.TextToSpeechSettings]::ResolveApiKey(
                $null, $null) } |
            Pester\Should -Throw '*https://fish.audio/app/api-keys*'
    }

    Pester\It 'resolves language names and tags to primary codes' {

        $dictionary = [System.Collections.Generic.Dictionary[string, string]]::
            new([System.StringComparer]::OrdinalIgnoreCase)

        $dictionary['English'] = 'en-US'
        $dictionary['en-US'] = 'en-US'
        $dictionary['Dutch'] = 'nl-NL'
        $dictionary['nl-NL'] = 'nl-NL'

        $result = [GenXdev.Helpers.TextToSpeechSettings]::
            ResolveLanguageCodes(
                [string[]]@('English', 'nl', 'en-US'), $dictionary)

        ($result -join ',') | Pester\Should -Be 'en,nl,en'
    }

    Pester\It 'rejects unknown languages' {

        $dictionary = [System.Collections.Generic.Dictionary[string, string]]::
            new([System.StringComparer]::OrdinalIgnoreCase)

        $dictionary['English'] = 'en-US'

        { [GenXdev.Helpers.TextToSpeechSettings]::ResolveLanguageCodes(
                [string[]]@('Klingon'), $dictionary) } |
            Pester\Should -Throw '*Unknown language*'
    }

    Pester\It 'builds cache keys from all audio-affecting inputs' {

        [GenXdev.Helpers.TextToSpeechAudioCache]::BuildKey(
            's3-pro-free', 'voice-1', [single]1.5, [single]0,
            'wav', 'hello') |
            Pester\Should -Be 'v3|s3-pro-free|voice-1|1.5|0|wav|hello'
    }

    Pester\It 'defaults to the s3-pro-free model' {

        [GenXdev.Helpers.TextToSpeechSettings]::DefaultModel |
            Pester\Should -Be 's3-pro-free'
    }

    Pester\It 'identifies free models that disallow custom prosody' {

        [GenXdev.Helpers.TextToSpeechSettings]::IsFreeModel('s3-pro-free') |
            Pester\Should -BeTrue
        [GenXdev.Helpers.TextToSpeechSettings]::IsFreeModel('s2.1-pro-free') |
            Pester\Should -BeTrue
        [GenXdev.Helpers.TextToSpeechSettings]::IsFreeModel('s3-pro') |
            Pester\Should -BeFalse
        [GenXdev.Helpers.TextToSpeechSettings]::IsFreeModel('s2.1-pro') |
            Pester\Should -BeFalse
    }
}
