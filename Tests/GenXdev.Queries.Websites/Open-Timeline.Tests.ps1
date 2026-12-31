###############################################################################
# URL construction tests for Open-Timeline.
# Every test uses -ReturnOnlyURL, so no browser is opened.

Pester\Describe 'Open-Timeline URL construction' {

    Pester\BeforeAll {

        # make the tests work when Pester is started directly from the editor
        if ($null -eq (Microsoft.PowerShell.Core\Get-Module -Name GenXdev)) {
            Microsoft.PowerShell.Core\Import-Module -Name GenXdev -ErrorAction Stop
        }

        function Get-TimelineQueryParameter {

            param(
                [Parameter(Mandatory = $true)][string] $Url,
                [Parameter(Mandatory = $true)][string] $Name
            )

            $query = ([System.Uri]$Url).Query.TrimStart('?')

            foreach ($part in ($query -split '&')) {
                if ($part.StartsWith($Name + '=')) {
                    return [System.Uri]::UnescapeDataString(
                        $part.Substring($Name.Length + 1))
                }
            }

            return $null
        }

        function ConvertFrom-TimelinePayload {

            param(
                [Parameter(Mandatory = $true)][string] $Payload
            )

            $base64 = $Payload.Replace('-', '+').Replace('_', '/')

            switch ($base64.Length % 4) {
                2 { $base64 += '==' }
                3 { $base64 += '=' }
            }

            $json = [System.Text.Encoding]::UTF8.GetString(
                [System.Convert]::FromBase64String($base64))

            return $json | Microsoft.PowerShell.Utility\ConvertFrom-Json
        }
    }

    Pester\It 'returns the plain application URL when nothing is configured' {

        GenXdev\Open-Timeline -ReturnOnlyURL |
            Pester\Should -Be 'https://timeline.genxdev.net/'
    }

    Pester\It 'encodes an empty typed configuration as an explicit defaults payload' {

        $config = [GenXdev.TimelineConfig]::new()

        GenXdev\Open-Timeline -Config $config -ReturnOnlyURL |
            Pester\Should -Be 'https://timeline.genxdev.net/?c=e30'
    }

    Pester\It 'encodes a legacy appearance value as a compact payload' {

        $url = GenXdev\Open-Timeline -FocusedNodeForeground 'red' -ReturnOnlyURL

        $payload = Get-TimelineQueryParameter -Url $url -Name 'c'

        $payload | Pester\Should -Not -BeNullOrEmpty

        $decoded = ConvertFrom-TimelinePayload -Payload $payload

        $decoded.ffg | Pester\Should -Be 'red'
        @($decoded.PSObject.Properties).Count | Pester\Should -Be 1
    }

    Pester\It 'maps RotationDelaySeconds to the rotation field' {

        $url = GenXdev\Open-Timeline -RotationDelaySeconds 42 -ReturnOnlyURL

        $decoded = ConvertFrom-TimelinePayload -Payload (
            Get-TimelineQueryParameter -Url $url -Name 'c')

        [int]$decoded.rot | Pester\Should -Be 42
    }

    Pester\It 'encodes a typed configuration' {

        $config = [GenXdev.TimelineConfig]::new()
        $config.Theme = [GenXdev.TimelineTheme]::Neon
        $config.BackgroundUrls = @(
            'https://example.com/one.jpg',
            'https://example.com/two.jpg'
        )
        $config.BackgroundRotationSeconds = 60
        $config.BackgroundFit = [GenXdev.TimelineBackgroundFit]::Contain
        $config.FocusedNodeCornerRadius = 5

        $url = GenXdev\Open-Timeline -Config $config -ReturnOnlyURL

        $decoded = ConvertFrom-TimelinePayload -Payload (
            Get-TimelineQueryParameter -Url $url -Name 'c')

        $decoded.theme | Pester\Should -Be 'Neon'
        ($decoded.bg -join ',') | Pester\Should -Be (
            'https://example.com/one.jpg,https://example.com/two.jpg')
        [int]$decoded.rot | Pester\Should -Be 60
        $decoded.bgf | Pester\Should -Be 'Contain'
        [int]$decoded.fncr | Pester\Should -Be 5
    }

    Pester\It 'encodes a profile name from a typed configuration' {

        $config = [GenXdev.TimelineConfig]::new()
        $config.FocusedNodeForeground = 'yellow'

        $url = GenXdev\Open-Timeline -Config $config -Profile 'Newyear' `
            -ReturnOnlyURL

        Get-TimelineQueryParameter -Url $url -Name 'p' |
            Pester\Should -Be 'Newyear'

        $decoded = ConvertFrom-TimelinePayload -Payload (
            Get-TimelineQueryParameter -Url $url -Name 'c')

        $decoded.ffg | Pester\Should -Be 'yellow'
    }

    Pester\It 'rejects a profile name without a configuration' {

        {
            GenXdev\Open-Timeline -ProfileName 'Newyear' -ReturnOnlyURL
        } | Pester\Should -Throw -ExpectedMessage '*requires -Config*'
    }

    Pester\It 'appends the selected language' {

        $url = GenXdev\Open-Timeline -Language English -ReturnOnlyURL

        $language = Get-TimelineQueryParameter -Url $url -Name 'lang'
        $payload = Get-TimelineQueryParameter -Url $url -Name 'c'

        $language | Pester\Should -Be 'en'
        $payload | Pester\Should -BeNullOrEmpty
    }

    Pester\It 'preserves the [All] language cycle marker' {

        $url = GenXdev\Open-Timeline -Language '[All]' -ReturnOnlyURL

        Get-TimelineQueryParameter -Url $url -Name 'lang' |
            Pester\Should -Be '[All]'
    }

    Pester\It 'combines a payload with a language' {

        $url = GenXdev\Open-Timeline -FocusedNodeForeground 'red' -Language Dutch `
            -ReturnOnlyURL

        $payload = Get-TimelineQueryParameter -Url $url -Name 'c'
        $language = Get-TimelineQueryParameter -Url $url -Name 'lang'

        $payload | Pester\Should -Not -BeNullOrEmpty
        $language | Pester\Should -Be 'nl'
    }

    Pester\It 'rejects -Config together with a legacy appearance parameter' {

        $config = [GenXdev.TimelineConfig]::new()

        {
            GenXdev\Open-Timeline -Config $config -FocusedNodeForeground 'red' `
                -ReturnOnlyURL
        } | Pester\Should -Throw
    }

    Pester\It 'rejects a URL over the configured budget' {

        $config = [GenXdev.TimelineConfig]::new()
        $config.BackgroundUrls = @(
            1..400 | Microsoft.PowerShell.Core\ForEach-Object { 'https://example.com/' + ('x' * 100) }
        )

        {
            GenXdev\Open-Timeline -Config $config -ReturnOnlyURL
        } | Pester\Should -Throw -ExpectedMessage '*exceeds the*'
    }
}
