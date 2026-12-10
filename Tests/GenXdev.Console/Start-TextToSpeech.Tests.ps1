###############################################################################
# Part of PowerShell module : GenXdev.Console
# Original cmdlet filename  : Start-TextToSpeech.Tests.ps1
# Original author           : René Vaessen / GenXdev
# Version                   : 3.39.0
###############################################################################

Pester\Describe 'Start-TextToSpeech' {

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

    Pester\It 'exposes the Fish Audio parameters' {

        $command = Microsoft.PowerShell.Core\Get-Command GenXdev\Start-TextToSpeech

        $command.Parameters.ContainsKey('VoiceId') |
            Pester\Should -BeTrue
        $command.Parameters.ContainsKey('Model') |
            Pester\Should -BeTrue
        $command.Parameters.ContainsKey('ApiKey') |
            Pester\Should -BeTrue
        $command.Parameters.ContainsKey('NoCache') |
            Pester\Should -BeTrue
    }

    Pester\It 'no longer exposes Edge-only parameters' {

        $command = Microsoft.PowerShell.Core\Get-Command GenXdev\Start-TextToSpeech

        $command.Parameters.ContainsKey('Pitch') |
            Pester\Should -BeFalse
        $command.Parameters.ContainsKey('Locale') |
            Pester\Should -BeFalse
        $command.Parameters.ContainsKey('VoiceName') |
            Pester\Should -BeFalse
    }

    Pester\It 'explains how to create an API key when none is configured' {

        Pester\InModuleScope 'GenXdev' {

            Pester\Mock Get-GenXdevPreference {
                return $null
            }

            { GenXdev\Start-TextToSpeech 'test' } |
                Pester\Should -Throw '*https://fish.audio/app/api-keys*'
        }
    }
}
