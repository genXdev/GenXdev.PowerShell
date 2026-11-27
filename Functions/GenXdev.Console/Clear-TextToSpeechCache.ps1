###############################################################################
<#
.SYNOPSIS
Clears the cached synthesized speech audio.

.DESCRIPTION
Removes all files from the text-to-speech audio cache at
%LOCALAPPDATA%\GenXdev.PowerShell\TextToSpeechCache. The cache is kept
automatically under a 100 MB limit, evicting the least-used entries first,
so clearing it is only needed to reclaim space or force fresh synthesis.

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

.EXAMPLE
Clear-TextToSpeechCache

Removes all cached speech audio and reports the reclaimed size.
#>
function Clear-TextToSpeechCache {

    [CmdletBinding(SupportsShouldProcess = $true)]
    param()

    process {

        $cacheDirectory = [GenXdev.Helpers.TextToSpeechAudioCache]::
        CacheDirectory

        if ($PSCmdlet.ShouldProcess(
            $cacheDirectory, 'Clear cached speech audio')) {

            $bytesRemoved = [GenXdev.Helpers.TextToSpeechAudioCache]::Clear()

            [pscustomobject]@{
                Path             = $cacheDirectory
                BytesRemoved     = $bytesRemoved
                MegabytesRemoved = [math]::Round(
                    $bytesRemoved / 1MB, 2)
            }
        }
    }

    end {
    }
}
