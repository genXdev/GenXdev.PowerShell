###############################################################################
<#
.SYNOPSIS
Opens an interactive timeline showing current time, date, century, and
millennium.

.DESCRIPTION
Opens a web-based interactive timeline.
Supports multiple languages and visual customization options.
Use -Config for the complete, strongly typed customization surface, or the
legacy appearance parameters for the classic color and border options.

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

.PARAMETER Private
Opens in incognito/private browsing mode

.PARAMETER Force
Force enable debugging port, stopping existing browsers if needed

.PARAMETER Edge
Opens in Microsoft Edge

.PARAMETER Chrome
Opens in Google Chrome

.PARAMETER Chromium
Opens in Microsoft Edge or Google Chrome, depending on what the default
browser is

.PARAMETER Firefox
Opens in Firefox

.PARAMETER All
Opens in all registered modern browsers

.PARAMETER Monitor
The monitor to use, 0 = default, -1 is discard, -2 = Configured secondary
monitor, defaults to Global:DefaultSecondaryMonitor or 2 if not found

.PARAMETER NoFullScreen
Don't open in fullscreen mode

.PARAMETER Width
The initial width of the webbrowser window

.PARAMETER Height
The initial height of the webbrowser window

.PARAMETER X
The initial X position of the webbrowser window

.PARAMETER Y
The initial Y position of the webbrowser window

.PARAMETER Left
Place browser window on the left side of the screen

.PARAMETER Right
Place browser window on the right side of the screen

.PARAMETER Top
Place browser window on the top side of the screen

.PARAMETER Bottom
Place browser window on the bottom side of the screen

.PARAMETER Centered
Place browser window in the center of the screen

.PARAMETER NoApplicationMode
Do show the browser controls

.PARAMETER BrowserExtensions
Don't prevent loading of browser extensions

.PARAMETER AcceptLang
Set the browser accept-lang http header

.PARAMETER KeysToSend
Keystrokes to send to the Browser window, see documentation for cmdlet
GenXdev\Send-Key

.PARAMETER FocusWindow
Focus the browser window after opening

.PARAMETER SetForeground
Set the browser window to foreground after opening

.PARAMETER Maximize
Maximize the window after positioning

.PARAMETER SetRestored
Restore the window to normal state after positioning

.PARAMETER RestoreFocus
Restore PowerShell window focus

.PARAMETER NewWindow
Don't re-use existing browser window, instead, create a new one

.PARAMETER PassThru
Returns a [System.Diagnostics.Process] object of the browserprocess

.PARAMETER SpectateOnly
Don't start a new game, just watch the AI play

.PARAMETER ReturnURL
Don't open webbrowser, just return the url

.PARAMETER ReturnOnlyURL
Don't open the webbrowser, just return the url

.PARAMETER Language
Override default browser language, or select [All] for rotation of all
languages every minute

.PARAMETER FocusedNodeBackground
Overwrite the css-color-style for painting the focused node's (In center)
background

.PARAMETER FocusedNodeForeground
Overwrite the css-color-style for painting the focused node's (in center)
foreground text

.PARAMETER UnFocusedNodeBackground
Overwrite the css-color-style for painting the focused node's (In center)
background

.PARAMETER UnFocusedNodeForeground
Overwrite the css-color-style for painting the unfocused node's (in center)
foreground text

.PARAMETER BorderLightColor
Overwrite the default css border-light-color colorstyle

.PARAMETER BorderDarkColor
Overwrite the default css border-dark-color colorstyle

.PARAMETER BorderWidth
Overwrite the default width for painting the node borders

.PARAMETER RotationDelaySeconds
Delay in seconds between background photo rotations

.PARAMETER Config
Complete timeline configuration as a GenXdev.TimelineConfig object. Covers
backgrounds, colors, fonts, labels, layout and time. Mutually exclusive with
the legacy appearance parameters above.

.PARAMETER ProfileName
Browser-local profile name carried in the link as the p query parameter.
Requires -Config or a legacy appearance parameter.

.PARAMETER FullScreen
Opens in fullscreen mode

.PARAMETER ApplicationMode
Hide the browser controls

.PARAMETER NoBrowserExtensions
Prevent loading of browser extensions

.PARAMETER DisablePopupBlocker
Disable the popup blocker

.PARAMETER SendKeyEscape
Escape control characters when sending keys

.PARAMETER SendKeyHoldKeyboardFocus
Prevent returning keyboard focus to PowerShell after sending keys

.PARAMETER SendKeyUseShiftEnter
Send Shift+Enter instead of regular Enter for line breaks

.PARAMETER SendKeyDelayMilliSeconds
Delay between sending different key sequences in milliseconds

.PARAMETER NoBorders
Removes the borders of the browser window

.PARAMETER SideBySide
Position browser window either fullscreen on different monitor than
PowerShell, or side by side with PowerShell on the same monitor

.PARAMETER SessionOnly
Use alternative settings stored in session for AI preferences

.PARAMETER ClearSession
Clear alternative settings stored in session for AI preferences

.PARAMETER SkipSession
Store settings only in persistent preferences without affecting session

.EXAMPLE
Open-Timeline -Language "English"

Opens an interactive timeline with Van Gogh-inspired visuals in English.

.EXAMPLE
timeline -mon 2

Opens timeline on monitor 2 using aliases.

.EXAMPLE
Open-Timeline -Private -Chrome -FullScreen

Opens timeline in Chrome incognito mode in fullscreen.

.EXAMPLE
$config = [GenXdev.TimelineConfig]::new()
$config.BackgroundUrls = @('https://example.com/photo.jpg')
$config.FocusedNodeForeground = 'yellow'
$config.BackgroundRotationSeconds = 60
Open-Timeline -Config $config

Opens the timeline with a custom background and a one-minute rotation.
#>
function Open-Timeline {

    [CmdletBinding(DefaultParameterSetName = 'LegacyAppearance')]
    [Alias('timeline')]

    param(
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Opens in incognito/private browsing mode'
        )]
        [Alias('incognito', 'inprivate')]
        [switch] $Private,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Force enable debugging port, stopping existing browsers if needed'
        )]
        [switch] $Force,
        ###############################################################################
        [Alias('e')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Opens in Microsoft Edge'
        )]
        [switch] $Edge,
        ###############################################################################
        [Alias('ch')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Opens in Google Chrome'
        )]
        [switch] $Chrome,
        ###############################################################################
        [Alias('c')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Opens in Microsoft Edge or Google Chrome, depending on what the default browser is'
        )]
        [switch] $Chromium,
        ###############################################################################
        [Alias('ff')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Opens in Firefox'
        )]
        [switch] $Firefox,
                ###############################################################################
        [Alias('pw')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = ('Use Playwright-managed browser instead of the ' +
                'OS-installed browser')
        )]
        [switch] $PlayWright,
        ###############################################################################
        [Alias('wk')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = ('Opens the Playwright-managed WebKit browser. ' +
                'Implies -PlayWright')
        )]
        [switch] $Webkit,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Run the browser without a visible window'
        )]
        [Alias('hl')]
        [switch] $Headless,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Opens in all registered modern browsers'
        )]
        [switch] $All,
        ###############################################################################
        [Alias('m', 'mon')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = "The monitor to use, 0 = default, -1 is discard, -2 = Configured secondary monitor, defaults to `Global:DefaultSecondaryMonitor or 2 if not found"
        )]
        [int] $Monitor = -2,
        ###############################################################################
        [Alias('nfs', 'nf')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = "Don't open in fullscreen mode"
        )]
        [switch] $NoFullScreen,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'The initial width of the webbrowser window'
        )]
        [int] $Width = -1,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'The initial height of the webbrowser window'
        )]
        [int] $Height = -1,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'The initial X position of the webbrowser window'
        )]
        [int] $X = -999999,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'The initial Y position of the webbrowser window'
        )]
        [int] $Y = -999999,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Place browser window on the left side of the screen'
        )]
        [switch] $Left,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Place browser window on the right side of the screen'
        )]
        [switch] $Right,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Place browser window on the top side of the screen'
        )]
        [switch] $Top,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Place browser window on the bottom side of the screen'
        )]
        [switch] $Bottom,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Place browser window in the center of the screen'
        )]
        [switch] $Centered,
        ###############################################################################
        [Alias('na', 'napp', 'noappmode')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Do show the browser controls'
        )]
        [switch] $NoApplicationMode,
        ###############################################################################
        [Alias('ext', 'Extensions')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = "Don't prevent loading of browser extensions"
        )]
        [switch] $BrowserExtensions,
        ###############################################################################
        [Alias('lang', 'locale')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Set the browser accept-lang http header'
        )]
        [string] $AcceptLang = $null,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = ('Keystrokes to send to the Browser window, ' +
                'see documentation for cmdlet GenXdev\Send-Key')
        )]
        [string[]] $KeysToSend,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Focus the browser window after opening'
        )]
        [Alias('fw', 'focus')]
        [switch] $FocusWindow,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Set the browser window to foreground after opening'
        )]
        [Alias('fg')]
        [switch] $SetForeground,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Maximize the window after positioning'
        )]
        [switch] $Maximize,
        ########################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Restore the window to normal state after positioning'
        )]
        [switch] $SetRestored,
        ###############################################################################

        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Restore PowerShell window focus'
        )]
        [Alias('rf', 'bg')]
        [switch] $RestoreFocus,
        ###############################################################################
        [Alias('nw', 'new')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = "Don't re-use existing browser window, instead, create a new one"
        )]
        [switch] $NewWindow,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Returns a [System.Diagnostics.Process] object of the browserprocess'
        )]
        [Alias('pt')]
        [switch]$PassThru,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            HelpMessage = "Don't start a new game, just watch the AI play"
        )]
        [switch] $SpectateOnly,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            HelpMessage = "Don't open webbrowser, just return the url"
        )]
        [switch] $ReturnURL,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            HelpMessage = 'After opening webbrowser, return the url'
        )]
        [switch] $ReturnOnlyURL,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            Position = 1,
            HelpMessage = 'Override default browser language, or select [All] for rotation of all languages every minute'
        )]
        [ValidateSet(
            'English',
            'Kotava',
            'Arabic',
            'German',
            'Spanish',
            'French',
            'Italian',
            'Japanese',
            'Korean',
            'Dutch',
            'Polish',
            'Portuguese',
            'Russian',
            'Thai',
            'Turkish',
            'Ukrainian',
            'Vietnamese',
            'Yiddish',
            'Chinese',
            '[All]')]
        [string] $Language,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'LegacyAppearance',
            HelpMessage = "Overwrite the css-color-style for painting the focused node's (In center) background"
        )]
        [string]$FocusedNodeBackground = $null,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'LegacyAppearance',
            HelpMessage = "Overwrite the css-color-style for painting the focused node's (in center) foreground text"
        )]
        [string]$FocusedNodeForeground = $null,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'LegacyAppearance',
            HelpMessage = "Overwrite the css-color-style for painting the focused node's (In center) background"
        )]
        [string]$UnFocusedNodeBackground = $null,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'LegacyAppearance',
            HelpMessage = "Overwrite the css-color-style for painting the unfocused node's (in center) foreground text"
        )]
        [string]$UnFocusedNodeForeground = $null,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'LegacyAppearance',
            HelpMessage = 'Overwrite the default css border-light-color colorstyle'
        )]
        [string]$BorderLightColor = $null,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'LegacyAppearance',
            HelpMessage = 'Overwrite the default css border-dark-color colorstyle'
        )]
        [string]$BorderDarkColor = $null,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'LegacyAppearance',
            HelpMessage = 'Overwrite the default width for painting the node borders'
        )]
        [int] $BorderWidth = 1,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'LegacyAppearance',
            HelpMessage = 'Delay in seconds between background photo rotations'
        )]
        [int] $RotationDelaySeconds = 300,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            HelpMessage = 'Browser-local profile name carried in the link; requires -Config or a legacy appearance parameter'
        )]
        [Alias('Profile', 'pn')]
        [string] $ProfileName = $null,
        ###############################################################################
        [parameter(
            Mandatory = $false,
            ParameterSetName = 'Config',
            HelpMessage = 'Complete timeline configuration as a GenXdev.TimelineConfig object'
        )]
        [GenXdev.TimelineConfig] $Config = $null,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Opens in fullscreen mode'
        )]
        [Alias('fs', 'f')]
        [switch] $FullScreen,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Hide the browser controls'
        )]
        [Alias('a', 'app', 'appmode')]
        [switch] $ApplicationMode,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Prevent loading of browser extensions'
        )]
        [Alias('de', 'ne', 'NoExtensions')]
        [switch] $NoBrowserExtensions,
        ###############################################################################
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Disable the popup blocker'
        )]
        [Alias('allowpopups')]
        [switch] $DisablePopupBlocker,
        ###############################################################################
        [Alias('Escape')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Escape control characters when sending keys'
        )]
        [switch] $SendKeyEscape,
        ###############################################################################
        [Alias('HoldKeyboardFocus')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Prevent returning keyboard focus to PowerShell after sending keys'
        )]
        [switch] $SendKeyHoldKeyboardFocus,
        ###############################################################################
        [Alias('UseShiftEnter')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Send Shift+Enter instead of regular Enter for line breaks'
        )]
        [switch] $SendKeyUseShiftEnter,
        ###############################################################################
        [Alias('DelayMilliSeconds')]
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Delay between sending different key sequences in milliseconds'
        )]
        [int] $SendKeyDelayMilliSeconds,
        ###############################################################################
        [Parameter(
            HelpMessage = 'Removes the borders of the browser window.'
        )]
        [Alias('nb')]
        [switch] $NoBorders,
        ###############################################################################
        [Parameter(
            HelpMessage = 'Position browser window either fullscreen on different monitor than PowerShell, or side by side with PowerShell on the same monitor.'
        )]
        [Alias('sbs')]
        [switch] $SideBySide,
        ###############################################################################
        [Parameter(
            HelpMessage = 'Use alternative settings stored in session for AI preferences'
        )]
        [switch] $SessionOnly,
        ###############################################################################
        [Parameter(
            HelpMessage = 'Clear alternative settings stored in session for AI preferences'
        )]
        [switch] $ClearSession,
        ###############################################################################
        [Parameter(
            HelpMessage = 'Store settings only in persistent preferences without affecting session'
        )]
        [Alias('FromPreferences')]
        [switch] $SkipSession
    )

    begin {

        # define supported languages for the timeline interface
        $supportedLanguages = @(
            @{ code = 'en'; name = 'English' }
            @{ code = 'avk'; name = 'Kotava' }
            @{ code = 'ar'; name = 'Arabic' }
            @{ code = 'de'; name = 'German' }
            @{ code = 'es'; name = 'Spanish' }
            @{ code = 'fr'; name = 'French' }
            @{ code = 'it'; name = 'Italian' }
            @{ code = 'ja'; name = 'Japanese' }
            @{ code = 'ko'; name = 'Korean' }
            @{ code = 'nl'; name = 'Dutch' }
            @{ code = 'pl'; name = 'Polish' }
            @{ code = 'pt'; name = 'Portuguese' }
            @{ code = 'ru'; name = 'Russian' }
            @{ code = 'th'; name = 'Thai' }
            @{ code = 'tr'; name = 'Turkish' }
            @{ code = 'uk'; name = 'Ukrainian' }
            @{ code = 'vi'; name = 'Vietnamese' }
            @{ code = 'yi'; name = 'Yiddish' }
            @{ code = 'zh'; name = 'Chinese' }
        )

        # capture explicitly bound legacy appearance parameters before they
        # are removed from the browser invocation
        $legacyAppearanceBound = @{
            FocusedNodeBackground    = $PSBoundParameters.ContainsKey('FocusedNodeBackground')
            FocusedNodeForeground    = $PSBoundParameters.ContainsKey('FocusedNodeForeground')
            UnFocusedNodeBackground  = $PSBoundParameters.ContainsKey('UnFocusedNodeBackground')
            UnFocusedNodeForeground  = $PSBoundParameters.ContainsKey('UnFocusedNodeForeground')
            BorderLightColor         = $PSBoundParameters.ContainsKey('BorderLightColor')
            BorderDarkColor          = $PSBoundParameters.ContainsKey('BorderDarkColor')
            BorderWidth              = $PSBoundParameters.ContainsKey('BorderWidth')
            RotationDelaySeconds     = $PSBoundParameters.ContainsKey('RotationDelaySeconds')
        }

        if ($PSBoundParameters.ContainsKey('Config')) {
            $null = $PSBoundParameters.Remove('Config')
        }

        # remove parameters specific to this function before passing to
        # open-webbrowser
        if ($PSBoundParameters.ContainsKey('Language')) {
            $null = $PSBoundParameters.Remove('Language')
        }

        if ($PSBoundParameters.ContainsKey('ProfileName')) {
            $null = $PSBoundParameters.Remove('ProfileName')
        }

        if ($PSBoundParameters.ContainsKey('FocusedNodeBackground')) {
            $null = $PSBoundParameters.Remove('FocusedNodeBackground')
        }

        if ($PSBoundParameters.ContainsKey('FocusedNodeForeground')) {
            $null = $PSBoundParameters.Remove('FocusedNodeForeground')
        }

        if ($PSBoundParameters.ContainsKey('UnFocusedNodeBackground')) {
            $null = $PSBoundParameters.Remove('UnFocusedNodeBackground')
        }

        if ($PSBoundParameters.ContainsKey('UnFocusedNodeForeground')) {
            $null = $PSBoundParameters.Remove('UnFocusedNodeForeground')
        }

        if ($PSBoundParameters.ContainsKey('BorderLightColor')) {
            $null = $PSBoundParameters.Remove('BorderLightColor')
        }

        if ($PSBoundParameters.ContainsKey('BorderDarkColor')) {
            $null = $PSBoundParameters.Remove('BorderDarkColor')
        }

        if ($PSBoundParameters.ContainsKey('BorderWidth')) {
            $null = $PSBoundParameters.Remove('BorderWidth')
        }

        if ($PSBoundParameters.ContainsKey('RotationDelaySeconds')) {
            $null = $PSBoundParameters.Remove('RotationDelaySeconds')
        }

        if ($PSBoundParameters.ContainsKey('ReturnUrl')) {
            $null = $PSBoundParameters.Remove('ReturnUrl')
        }
    }

    process {

        # build the compact configuration payload from either the typed
        # configuration object or the legacy appearance parameters
        $configObject = $null

        if ($PSCmdlet.ParameterSetName -eq 'Config') {

            $configObject = $Config
        }
        else {

            $hasLegacyAppearance = $false

            foreach ($name in $legacyAppearanceBound.Keys) {
                if ($legacyAppearanceBound[$name]) {
                    $hasLegacyAppearance = $true
                    break
                }
            }

            if ($hasLegacyAppearance) {

                $configObject = [GenXdev.TimelineConfig]::new()

                if ($legacyAppearanceBound.FocusedNodeBackground -and
                    -not [String]::IsNullOrWhiteSpace($FocusedNodeBackground)) {
                    $configObject.FocusedNodeBackground = $FocusedNodeBackground
                }

                if ($legacyAppearanceBound.FocusedNodeForeground -and
                    -not [String]::IsNullOrWhiteSpace($FocusedNodeForeground)) {
                    $configObject.FocusedNodeForeground = $FocusedNodeForeground
                }

                if ($legacyAppearanceBound.UnFocusedNodeBackground -and
                    -not [String]::IsNullOrWhiteSpace($UnFocusedNodeBackground)) {
                    $configObject.UnFocusedNodeBackground = $UnFocusedNodeBackground
                }

                if ($legacyAppearanceBound.UnFocusedNodeForeground -and
                    -not [String]::IsNullOrWhiteSpace($UnFocusedNodeForeground)) {
                    $configObject.UnFocusedNodeForeground = $UnFocusedNodeForeground
                }

                if ($legacyAppearanceBound.BorderLightColor -and
                    -not [String]::IsNullOrWhiteSpace($BorderLightColor)) {
                    $configObject.BorderLightColor = $BorderLightColor
                }

                if ($legacyAppearanceBound.BorderDarkColor -and
                    -not [String]::IsNullOrWhiteSpace($BorderDarkColor)) {
                    $configObject.BorderDarkColor = $BorderDarkColor
                }

                if ($legacyAppearanceBound.BorderWidth) {
                    $configObject.BorderWidth = $BorderWidth
                }

                if ($legacyAppearanceBound.RotationDelaySeconds) {
                    $configObject.BackgroundRotationSeconds = $RotationDelaySeconds
                }
            }
        }

        $queryParts = [System.Collections.Generic.List[string]]::new()
        $normalizedProfileName = if ($null -ne $ProfileName) {
            $ProfileName.Trim()
        }
        else {
            ''
        }

        if ($normalizedProfileName.Length -gt 0 -and $null -eq $configObject) {
            throw ('The -ProfileName parameter requires -Config or a legacy ' +
                'appearance parameter.')
        }

        if ($null -ne $configObject) {

            $payload = [GenXdev.TimelineConfigQuery]::ToBase64Url($configObject)

            $queryParts.Add("c=$payload")
        }

        if ($normalizedProfileName.Length -gt 0) {
            $queryParts.Add('p=' + [Uri]::EscapeDataString($normalizedProfileName))
        }

        # handle language selection if specified by user
        if (-not [String]::IsNullOrWhiteSpace($Language)) {

            # lookup language code from supported languages array
            $langCode = if ($Language -eq '[All]') {
                '[All]'
            }
            else {
                $supportedLanguages |
                    Microsoft.PowerShell.Core\Where-Object { $_.name -eq $Language } |
                    Microsoft.PowerShell.Utility\Select-Object -ExpandProperty code
            }

            if (-not [String]::IsNullOrWhiteSpace($langCode)) {
                $queryParts.Add('lang=' + [Uri]::EscapeDataString($langCode))
            }
        }

        $queryParams = if ($queryParts.Count -gt 0) { '?' + ($queryParts -join '&') } else { '' }

        # construct the complete timeline url
        $url = "https://timeline.genxdev.net/$queryParams"

        if ($url.Length -gt [GenXdev.TimelineConfigLimits]::MaxUrlLength) {
            throw ('The timeline configuration URL is ' + $url.Length +
                ' characters long, which exceeds the ' +
                [GenXdev.TimelineConfigLimits]::MaxUrlLength +
                ' character limit. Use fewer background URLs or a background manifest.')
        }

        # output verbose information about parameter construction
        Microsoft.PowerShell.Utility\Write-Verbose ('Building URL with ' +
            "parameters: $queryParams")

        # handle return url only scenario without opening browser
        if ($ReturnOnlyURL) {
            Microsoft.PowerShell.Utility\Write-Output $url
            return
        }

        # configure default browser behavior settings for timeline display
        if (-not $PSBoundParameters.ContainsKey('NoApplicationMode')) {

            $null = $PSBoundParameters.Add('ApplicationMode', $true)

            if (-not $PSBoundParameters.ContainsKey('NewWindow')) {

                $null = $PSBoundParameters.Add('NewWindow', $true)
            }

            if (-not $PSBoundParameters.ContainsKey('FullScreen')) {

                $null = $PSBoundParameters.Add('FullScreen', $true)
            }
        }

        # remove the nofullscreen parameter as it's not used by open-webbrowser
        if ($PSBoundParameters.ContainsKey('NoFullScreen')) {

            $null = $PSBoundParameters.Remove('NoFullScreen')
        }

        # remove the noapplicationmode parameter as it's not used by
        # open-webbrowser
        if ($PSBoundParameters.ContainsKey('NoApplicationMode')) {

            $null = $PSBoundParameters.Remove('NoApplicationMode')
        }

        # configure browser extension settings based on user preference
        if (-not $PSBoundParameters.ContainsKey('BrowserExtensions')) {

            $null = $PSBoundParameters.Add('NoBrowserExtensions', $true)
        }
        else {

            $null = $PSBoundParameters.Remove('BrowserExtensions')
        }

        # add the constructed url to the parameters for open-webbrowser
        if (-not $PSBoundParameters.ContainsKey('Url')) {

            $null = $PSBoundParameters.Add('Url', $url)
        }

        # copy matching parameters between this function and open-webbrowser
        $invocationArguments = GenXdev\Copy-IdenticalParamValues `
            -BoundParameters $PSBoundParameters `
            -FunctionName 'GenXdev\Open-Webbrowser' `
            -DefaultValues (Microsoft.PowerShell.Utility\Get-Variable `
                -Scope Local -ErrorAction SilentlyContinue)

        # open the timeline in the web browser with configured parameters
        GenXdev\Open-Webbrowser @invocationArguments

        # return url if requested by user
        if ($ReturnURL) {

            Microsoft.PowerShell.Utility\Write-Output $url
        }
    }

    end {
    }
}
###############################################################################