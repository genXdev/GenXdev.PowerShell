###############################################################################
# Part of PowerShell module : GenXdev.Console
# Original cmdlet filename  : Set-TextToSpeechVoice.Tests.ps1
# Original author           : René Vaessen / GenXdev
# Version                   : 3.38.0
###############################################################################

Pester\Describe 'Set-TextToSpeechVoice' {

    Pester\It 'stores the selected voice id as the default' {

        Pester\InModuleScope 'GenXdev' {

            Pester\Mock Set-GenXdevPreference { }

            GenXdev\Set-TextToSpeechVoice -Id 'voice-123' -Confirm:$false

            Pester\Should -Invoke Set-GenXdevPreference -Times 1 `
                -ParameterFilter {
                    $Name -eq 'FishAudio_VoiceId' -and
                    $Value -eq 'voice-123'
                }
        }
    }

    Pester\It 'clears the stored default voice' {

        Pester\InModuleScope 'GenXdev' {

            Pester\Mock Remove-GenXdevPreference { }

            GenXdev\Set-TextToSpeechVoice -Clear -Confirm:$false

            Pester\Should -Invoke Remove-GenXdevPreference -Times 1 `
                -ParameterFilter {
                    $Name -eq 'FishAudio_VoiceId'
                }
        }
    }
}
