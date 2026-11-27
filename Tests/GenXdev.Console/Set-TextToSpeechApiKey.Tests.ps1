###############################################################################
# Part of PowerShell module : GenXdev.Console
# Original cmdlet filename  : Set-TextToSpeechApiKey.Tests.ps1
# Original author           : René Vaessen / GenXdev
# Version                   : 3.38.0
###############################################################################

Pester\Describe 'Set-TextToSpeechApiKey' {

    Pester\It 'stores the API key when validation is skipped' {

        Pester\InModuleScope 'GenXdev' {

            Pester\Mock Set-GenXdevPreference { }

            GenXdev\Set-TextToSpeechApiKey -ApiKey 'test-key' `
                -SkipValidation `
                -Confirm:$false

            Pester\Should -Invoke Set-GenXdevPreference -Times 1 `
                -ParameterFilter {
                    $Name -eq 'FishAudio_ApiKey' -and
                    $Value -eq 'test-key'
                }
        }
    }

    Pester\It 'stores a session-only API key in session preferences' {

        Pester\InModuleScope 'GenXdev' {

            Pester\Mock Set-GenXdevPreference { }

            GenXdev\Set-TextToSpeechApiKey -ApiKey 'session-key' `
                -SkipValidation `
                -SessionOnly `
                -Confirm:$false

            Pester\Should -Invoke Set-GenXdevPreference -Times 1 `
                -ParameterFilter {
                    $Name -eq 'FishAudio_ApiKey' -and
                    $Value -eq 'session-key' -and
                    $SessionOnly
                }
        }
    }
}
