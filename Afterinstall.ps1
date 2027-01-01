
@('Microsoft.PowerShell.Management', 'Microsoft.PowerShell.Diagnostics', 'Microsoft.PowerShell.Utility') | Microsoft.PowerShell.Core\Import-Module
$moduleRoot = [IO.Path]::GetFullPath($PSScriptRoot)
$extra = [IO.Path]::GetFullPath("$PSScriptRoot\lib")

if (-not ("$Env:Path".Contains(";$extra"))) {

    $Env:Path = "$($Env:Path);$extra"
}

# NuGet packages declared as module requirements in packages.json
$packages = Microsoft.PowerShell.Management\Get-Content -LiteralPath (Microsoft.PowerShell.Management\Join-Path $moduleRoot 'packages.json') -Raw |
    Microsoft.PowerShell.Utility\ConvertFrom-Json -AsHashtable
$requiredPackages = @($packages.Values | Microsoft.PowerShell.Core\Where-Object { $_.RequiredByModule -eq $true })

$requiredFiles = @(
    foreach ($package in $requiredPackages) {

        foreach ($file in @($package.Assemblies)) { $file }
        foreach ($file in @($package.NativeFiles)) { if ($file) { $file } }
    }
)

$missingFiles = @($requiredFiles | Microsoft.PowerShell.Core\Where-Object {
    -not (Microsoft.PowerShell.Management\Test-Path -LiteralPath (Microsoft.PowerShell.Management\Join-Path $extra $_) -PathType Leaf)
})

if ($missingFiles.Count -gt 0) {

    # resolves nuget.exe from the PATH, the winget link directory, or the winget package directory
    $resolveNuGetCli = {

        $nugetCommand = Microsoft.PowerShell.Core\Get-Command 'nuget' -ErrorAction SilentlyContinue |
            Microsoft.PowerShell.Utility\Select-Object -First 1
        if ($nugetCommand) { return $nugetCommand.Source }

        $nugetSymlink = "${env:LOCALAPPDATA}\Microsoft\WinGet\Links\nuget.exe"
        if ([System.IO.File]::Exists($nugetSymlink)) { return $nugetSymlink }

        $foundExe = Microsoft.PowerShell.Management\Get-ChildItem -LiteralPath "${env:LOCALAPPDATA}\Microsoft\WinGet" `
            -Filter 'nuget.exe' -Recurse -ErrorAction SilentlyContinue |
            Microsoft.PowerShell.Utility\Select-Object -First 1
        if ($foundExe) { return $foundExe.FullName }

        return $null
    }

    $nugetExe = & $resolveNuGetCli

    if (-not $nugetExe) {

        Microsoft.PowerShell.Utility\Write-Host 'NuGet CLI not found. Installing NuGet CLI...'
        Microsoft.PowerShell.Core\Import-Module 'Microsoft.WinGet.Client' -ErrorAction Stop
        $null = Microsoft.WinGet.Client\Install-WinGetPackage -Id 'Microsoft.NuGet' -MatchOption EqualsCaseInsensitive

        $env:Path = [System.Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
            [System.Environment]::GetEnvironmentVariable('Path', 'User')

        $nugetExe = & $resolveNuGetCli
        if (-not $nugetExe) {
            throw 'nuget.exe was not found after installation'
        }
    }

    # shares the on-demand NuGet package cache
    $destination = Microsoft.PowerShell.Management\Join-Path $env:LOCALAPPDATA 'GenXdev\NuGetPackages'
    $null = Microsoft.PowerShell.Management\New-Item -Path $destination -ItemType Directory -Force

    # looks up the exact package file for each assembly as resolved by the build
    $deps = Microsoft.PowerShell.Management\Get-Content -LiteralPath (Microsoft.PowerShell.Management\Join-Path $extra 'GenXdev.deps.json') -Raw |
        Microsoft.PowerShell.Utility\ConvertFrom-Json -AsHashtable
    $target = $deps.targets[$deps.runtimeTarget.name]
    if (-not $target) {
        throw "Runtime target not found in GenXdev.deps.json: $($deps.runtimeTarget.name)"
    }

    $targetKeys = @{}
    foreach ($targetKey in $target.Keys) { $targetKeys[$targetKey] = $targetKey }

    $assetLocations = @{}
    foreach ($packageKey in $target.Keys) {

        foreach ($section in @('runtime', 'native')) {

            if (-not $target[$packageKey].ContainsKey($section)) { continue }
            foreach ($relativePath in $target[$packageKey][$section].Keys) {

                $localPath = $target[$packageKey][$section][$relativePath].localPath
                if ($localPath -and -not $assetLocations.ContainsKey($localPath)) {

                    $assetLocations[$localPath] = @{
                        Package      = $packageKey
                        RelativePath = $relativePath
                    }
                }
            }
        }
    }

    # NuGet normalizes package versions in directory names (1.0.119 becomes 1.0.119.0)
    $normalizeVersion = {
        param($VersionText)
        $parts = @((($VersionText -split '-')[0]) -split '\.' |
            Microsoft.PowerShell.Core\ForEach-Object { [int]$_ })
        while ($parts.Count -lt 4) { $parts += 0 }
        return ($parts[0..3] -join '.')
    }

    $packageDirCache = @{}
    $findPackageDir = {
        param($PackageKey)
        if ($packageDirCache.ContainsKey($PackageKey)) {
            return $packageDirCache[$PackageKey]
        }

        $parts = $PackageKey -split '/'
        $packageId = $parts[0]
        $wantedVersion = & $normalizeVersion $parts[1]
        $prefix = "$packageId."
        $dir = Microsoft.PowerShell.Management\Get-ChildItem -LiteralPath $destination -Directory `
            -ErrorAction SilentlyContinue |
            Microsoft.PowerShell.Core\Where-Object {
                $_.Name.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase) -and
                ($_.Name.Substring($prefix.Length) -match '^\d+(\.\d+)*$') -and
                ((& $normalizeVersion $_.Name.Substring($prefix.Length)) -eq $wantedVersion)
            } |
            Microsoft.PowerShell.Utility\Select-Object -First 1
        $packageDirCache[$PackageKey] = $dir
        return $dir
    }

    $hasPackageDir = {
        param($PackageKey)
        return [bool](& $findPackageDir $PackageKey)
    }

    $closurePackages = [System.Collections.Generic.HashSet[string]]::new(
        [System.StringComparer]::OrdinalIgnoreCase)
    foreach ($package in $requiredPackages) {

        $rootKey = $targetKeys["$($package.PackageId)/$($package.Version)"]
        if (-not $rootKey) {
            throw "Package not found in GenXdev.deps.json: $($package.PackageId)/$($package.Version)"
        }

        if (-not (& $hasPackageDir $rootKey)) {

            Microsoft.PowerShell.Utility\Write-Host "Installing $($package.PackageId) $($package.Version)..."
            & $nugetExe install $package.PackageId -Version $package.Version `
                -OutputDirectory $destination -NonInteractive `
                -Source 'https://api.nuget.org/v3/index.json' | Microsoft.PowerShell.Core\Out-Null

            if ($LASTEXITCODE -ne 0) {
                throw "NuGet install failed for $($package.PackageId) $($package.Version)"
            }
            $packageDirCache.Remove($rootKey)
        }

        # walks the dependency graph to collect every required package
        $closure = [System.Collections.Generic.HashSet[string]]::new(
            [System.StringComparer]::OrdinalIgnoreCase)
        $pending = [System.Collections.Generic.Queue[string]]::new()
        $pending.Enqueue($rootKey)
        while ($pending.Count -gt 0) {

            $current = $pending.Dequeue()
            if (-not $closure.Add($current)) { continue }
            $currentKey = $targetKeys[$current]
            if (-not $currentKey) { continue }
            $null = $closurePackages.Add($currentKey)
            $entry = $target[$currentKey]
            if ($entry.ContainsKey('dependencies')) {

                foreach ($dependencyName in $entry.dependencies.Keys) {
                    $pending.Enqueue("$dependencyName/$($entry.dependencies[$dependencyName])")
                }
            }
        }
    }

    # installs dependency packages that the root installs did not lay out
    foreach ($packageKey in $closurePackages) {

        if (& $hasPackageDir $packageKey) { continue }

        $parts = $packageKey -split '/'
        $packageId = $parts[0]
        $packageVersion = $parts[1]
        Microsoft.PowerShell.Utility\Write-Host "Installing ${packageId} ${packageVersion}..."
        & $nugetExe install $packageId -Version $packageVersion `
            -OutputDirectory $destination -NonInteractive `
            -Source 'https://api.nuget.org/v3/index.json' | Microsoft.PowerShell.Core\Out-Null

        if ($LASTEXITCODE -ne 0) {
            throw "NuGet install failed for ${packageId} ${packageVersion}"
        }

        $packageDirCache.Remove($packageKey)
        if (-not (& $hasPackageDir $packageKey)) {
            throw "NuGet package directory not found after install: ${packageId}.${packageVersion}"
        }
    }

    foreach ($file in $missingFiles) {

        if (-not $assetLocations.ContainsKey($file)) {
            throw "No dependency entry found for ${file}"
        }

        $asset = $assetLocations[$file]
        $packageDir = & $findPackageDir $asset.Package
        if (-not $packageDir) {
            throw "NuGet package directory not found: $($asset.Package)"
        }

        $source = Microsoft.PowerShell.Management\Join-Path $packageDir.FullName ($asset.RelativePath -replace '/', '\')
        if (-not (Microsoft.PowerShell.Management\Test-Path -LiteralPath $source -PathType Leaf)) {
            throw "NuGet package file not found: ${source}"
        }

        Microsoft.PowerShell.Management\Copy-Item -LiteralPath $source -Destination (Microsoft.PowerShell.Management\Join-Path $extra $file) -Force
    }
}

# load the managed package assemblies before the module itself is imported
$loadedAssemblyNames = @([System.AppDomain]::CurrentDomain.GetAssemblies() |
    Microsoft.PowerShell.Core\ForEach-Object { $_.GetName().Name })

foreach ($package in $requiredPackages) {

    foreach ($file in @($package.Assemblies)) {

        if (-not $file) { continue }

        $assemblyPath = Microsoft.PowerShell.Management\Join-Path $extra $file
        if (-not (Microsoft.PowerShell.Management\Test-Path -LiteralPath $assemblyPath -PathType Leaf)) {
            throw "Module assembly not found: ${assemblyPath}"
        }

        if ($loadedAssemblyNames -notcontains [System.IO.Path]::GetFileNameWithoutExtension($file)) {
            [System.Reflection.Assembly]::LoadFrom($assemblyPath) | Microsoft.PowerShell.Core\Out-Null
            $loadedAssemblyNames += [System.IO.Path]::GetFileNameWithoutExtension($file)
        }
    }
}

Microsoft.PowerShell.Core\Get-Module GenXdev.AI, GenXdev.Coding, GenXdev.Console, GenXdev.Data, GenXdev.FileSystem, GenXdev.Helpers, GenXdev.Media, GenXdev.Queries, GenXdev.Webbrowser, GenXdev.Windows -ErrorAction SilentlyContinue |
Microsoft.PowerShell.Core\ForEach-Object Name |
Microsoft.PowerShell.Utility\Select-Object -Unique |
Microsoft.PowerShell.Core\ForEach-Object {

    $null = PowerShellGet\Uninstall-Module -Name $_ -Force -Confirm:$False -AllVersions
}
