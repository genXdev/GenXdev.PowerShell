###############################################################################
# Part of PowerShell module : GenXdev.Console
# Original cmdlet filename  : Get-TextToSpeechVoice.Tests.ps1
# Original author           : René Vaessen / GenXdev
# Version                   : 3.38.0
###############################################################################

Pester\Describe 'Get-TextToSpeechVoice' {

    Pester\BeforeEach {

        $script:originalFishKey = $env:FISH_API_KEY
        $script:originalFishAudioKey = $env:FISH_AUDIO_API_KEY

        $env:FISH_API_KEY = $null
        $env:FISH_AUDIO_API_KEY = $null

        Pester\InModuleScope 'GenXdev' {
            Pester\Mock Get-GenXdevPreference -MockWith { $null }
        }
    }

    Pester\AfterEach {

        $env:FISH_API_KEY = $script:originalFishKey
        $env:FISH_AUDIO_API_KEY = $script:originalFishAudioKey
    }

    Pester\It 'uses Title as the default positional parameter' {

        $parameter = (Microsoft.PowerShell.Core\Get-Command `
            GenXdev\Get-TextToSpeechVoice).Parameters['Title']

        $attribute = $parameter.Attributes | Microsoft.PowerShell.Core\Where-Object {
            $_ -is [System.Management.Automation.ParameterAttribute]
        }

        $attribute.Position | Pester\Should -Be 0
    }

    Pester\It 'does not expose a sort parameter' {

        $command = Microsoft.PowerShell.Core\Get-Command GenXdev\Get-TextToSpeechVoice

        $command.Parameters.ContainsKey('SortBy') |
            Pester\Should -BeFalse
    }

    Pester\It 'explains how to create an API key when none is configured' {

        { GenXdev\Get-TextToSpeechVoice 'Bart Simpson' } |
            Pester\Should -Throw '*https://fish.audio/app/api-keys*'
    }
}
