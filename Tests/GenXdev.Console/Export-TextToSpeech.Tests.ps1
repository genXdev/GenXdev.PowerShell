###############################################################################
# Part of PowerShell module : GenXdev.Console
# Original cmdlet filename  : Export-TextToSpeech.Tests.ps1
# Original author           : René Vaessen / GenXdev
# Version                   : 3.38.0
###############################################################################

Pester\Describe 'Export-TextToSpeech' {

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

    Pester\It 'rejects output extensions other than mp3 and wav' {

        $path = Microsoft.PowerShell.Management\Join-Path $TestDrive 'output.ogg'

        { GenXdev\Export-TextToSpeech 'hello' $path } |
            Pester\Should -Throw '*mp3 or .wav*'
    }

    Pester\It 'does not overwrite an existing file without -Force' {

        $path = Microsoft.PowerShell.Management\Join-Path $TestDrive 'existing.mp3'

        Microsoft.PowerShell.Management\Set-Content -LiteralPath $path -Value 'existing'

        { GenXdev\Export-TextToSpeech 'hello' $path } |
            Pester\Should -Throw '*already exists*'
    }

    Pester\It 'explains how to create an API key when none is configured' {

        $path = Microsoft.PowerShell.Management\Join-Path $TestDrive 'nokey.mp3'

        { GenXdev\Export-TextToSpeech 'hello' $path } |
            Pester\Should -Throw '*https://fish.audio/app/api-keys*'
    }

    Pester\It 'rejects empty text' {

        $path = Microsoft.PowerShell.Management\Join-Path $TestDrive 'empty.mp3'

        { GenXdev\Export-TextToSpeech '' $path -ApiKey 'test-key' } |
            Pester\Should -Throw '*No text to synthesize*'
    }
}
