function Start-GenXdevMCPServer {
    <#
    .SYNOPSIS
        Starts the GenXdev MCP server that exposes PowerShell cmdlets as tools.

    .DESCRIPTION
        This function starts an HTTP server that implements the Model Context Protocol (MCP)
        server pattern, exposing PowerShell cmdlets as callable tools. The server provides
        endpoints for listing available tools and executing them, similar to the TypeScript
        example but using PowerShell's ExposedCmdLets functionality.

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

    .PARAMETER Port
        The port on which the server will listen. Default is 2175.

    .PARAMETER ExposedCmdLets
        Array of PowerShell command definitions to expose as tools.

    .PARAMETER NoConfirmationToolFunctionNames
        Array of command names that can execute without user confirmation.

    .PARAMETER StopExisting
        Stop any existing server running on the specified port.

    .PARAMETER MaxOutputLength
        Maximum length of tool output in characters. Output exceeding this length will be trimmed with a warning message. Default is 75000 characters (100KB).

    .PARAMETER Stdio
        Serves the Model Context Protocol on stdin and stdout instead of HTTP, for
        a client that launches this process itself. No port is opened and no bearer
        token is consulted, since only the process that started this server can
        reach its standard streams. Everything the exposed cmdlets print goes to
        stderr, so stdout carries protocol messages only.

    .EXAMPLE
        Start-GenXdevMCPServer -Port 2175

    .EXAMPLE
        Start-GenXdevMCPServer -Stdio

        Serves the Model Context Protocol on stdin and stdout for the client that
        launched this process.

    .EXAMPLE
        $exposedCmdlets = @(
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name = "Get-Process"
                Description = "Get running processes"
                AllowedParams = @("Name", "Id")
                Confirm = $false
            }
        )
        Start-GenXdevMCPServer -Port 2175 -ExposedCmdLets $exposedCmdlets
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', '')]
    param (
        [Parameter(
            Mandatory = $false,
            HelpMessage = 'The port on which the MCP server will listen ' +
            '(default: 2175)'
        )]
        [int]$Port = 2175,

        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Array of PowerShell command definitions to ' +
            'expose as MCP tools'
        )]
        [GenXdev.Helpers.ExposedCmdletDefinition[]]$ExposedCmdLets = @(),

        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Array of command names that can execute ' +
            'without user confirmation'
        )]
        [string[]]$NoConfirmationToolFunctionNames = @(),

        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Stop any existing MCP server running on the ' +
            'specified port before starting a new one'
        )]
        [switch]$StopExisting,

        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Maximum length of tool output in characters ' +
            'before trimming (default: 75000)'
        )]
        [int]$MaxOutputLength = 75000,

        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Authentication token required for clients ' +
            'to connect to the MCP server'
        )]
        [string]$Token = $null,

        [Parameter(
            Mandatory = $false,
            HelpMessage = 'Serve the Model Context Protocol on stdin ' +
            'and stdout instead of HTTP'
        )]
        [switch]$Stdio
    )

    function Stop-GenXdevMCPServer {
        <#
    .SYNOPSIS
        Stops the GenXdev MCP server.

    .DESCRIPTION
        This function stops the GenXdev MCP server if it's running.

    .PARAMETER Port
        The port of the server to stop. If not specified, stops the globally tracked server.

    .EXAMPLE
        Stop-GenXdevMCPServer -Port 2175
    #>
        [CmdletBinding(SupportsShouldProcess)]
        param (
            [int]$Port
        )

        $psRootPath = GenXdev\Get-PowerShellRoot

        if ($script:GenXdevMCPServer -and $script:GenXdevMCPServer.Listener) {
            if (-not $Port -or $script:GenXdevMCPServer.Port -eq $Port) {
                if ($PSCmdlet.ShouldProcess("MCP Server on port $($script:GenXdevMCPServer.Port)", "Stop server")) {
                    Microsoft.PowerShell.Utility\Write-Host "Stopping GenXdev MCP server on port $($script:GenXdevMCPServer.Port)..." -ForegroundColor Yellow
                    $script:GenXdevMCPServer.Listener.Stop()
                    $script:GenXdevMCPServer.Listener.Close()
                    $script:GenXdevMCPServer = $null
                    Microsoft.PowerShell.Utility\Write-Host 'Server stopped.' -ForegroundColor Green
                }
            }
        }
        else {
            Microsoft.PowerShell.Utility\Write-Host 'No server is currently running.' -ForegroundColor Gray
        }
    }

    # Helper functions (nested to avoid module scope exposure)
    function HandleGenXdevMCPServerSSERequest {
        param(
            [System.Net.HttpListenerRequest]$Request,
            [System.Net.HttpListenerResponse]$Response,
            [hashtable[]]$Functions
        )

        try {
            Microsoft.PowerShell.Utility\Write-Host 'Establishing SSE connection for legacy transport' -ForegroundColor Yellow

            # Set SSE headers
            $Response.ContentType = 'text/event-stream'
            $Response.Headers.Add('Cache-Control', 'no-cache')
            $Response.Headers.Add('Access-Control-Allow-Origin', '*')
            $Response.Headers.Add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
            $Response.Headers.Add('Access-Control-Allow-Headers', 'Content-Type, Last-Event-ID')

            # Don't set Content-Length for SSE
            $Response.SendChunked = $true

            # Send initial endpoint event for legacy SSE transport
            $endpointEvent = @{
                method = 'notifications/message'
                params = @{
                    endpoint = '/mcp'
                }
            }

            # Fix: Use deeper JSON serialization depth
            $sseData = "event: endpoint`ndata: $($endpointEvent | Microsoft.PowerShell.Utility\ConvertTo-Json -Compress -Depth 10)`n`n"
            $sseBytes = [System.Text.Encoding]::UTF8.GetBytes($sseData)
            $Response.OutputStream.Write($sseBytes, 0, $sseBytes.Length)
            $Response.OutputStream.Flush()

            # Send initialization capabilities
            $initEvent = @{
                jsonrpc = '2.0'
                method  = 'notifications/initialized'
                params  = @{
                    protocolVersion = '2024-11-05'
                    capabilities    = @{
                        tools = @{
                            listChanged = $true
                        }
                    }
                    serverInfo      = @{
                        name    = 'GenXdev-PowerShell-MCP-Server'
                        version = '3.38.0'
                    }
                }
            }

            # Fix: Use deeper JSON serialization depth
            $initSseData = "event: message`ndata: $($initEvent | Microsoft.PowerShell.Utility\ConvertTo-Json -Compress -Depth 10)`n`n"
            $initSseBytes = [System.Text.Encoding]::UTF8.GetBytes($initSseData)
            $Response.OutputStream.Write($initSseBytes, 0, $initSseBytes.Length)
            $Response.OutputStream.Flush()

            Microsoft.PowerShell.Utility\Write-Host 'SSE connection established, keeping alive...' -ForegroundColor Green

            # Fix: Reduce heartbeat frequency and add connection validation
            $heartbeatCount = 0
            while ($Response.OutputStream.CanWrite -and $listener.IsListening) {
                try {
                    # Check if client is still connected before sleeping
                    if (-not $Response.OutputStream.CanWrite) {
                        Microsoft.PowerShell.Utility\Write-Host 'Client disconnected, ending SSE session' -ForegroundColor Yellow
                        break
                    }

                    Microsoft.PowerShell.Utility\Start-Sleep -Seconds 10  # Reduced from 30 to 10 seconds
                    $heartbeatCount++

                    # Send heartbeat with better error handling
                    $heartbeat = "event: heartbeat`ndata: {`"timestamp`": `"$(Microsoft.PowerShell.Utility\Get-Date -Format 'yyyy-MM-ddTHH:mm:ss.fffZ')`", `"count`": $heartbeatCount}`n`n"
                    $heartbeatBytes = [System.Text.Encoding]::UTF8.GetBytes($heartbeat)

                    # Check connection before writing
                    if ($Response.OutputStream.CanWrite) {
                        $Response.OutputStream.Write($heartbeatBytes, 0, $heartbeatBytes.Length)
                        $Response.OutputStream.Flush()
                        # Reduced heartbeat logging frequency
                        if ($heartbeatCount % 6 -eq 0) {
                            # Log every 6th heartbeat (every minute)
                            Microsoft.PowerShell.Utility\Write-Host "SSE heartbeat #$heartbeatCount" -ForegroundColor DarkGray
                        }
                    }
                    else {
                        Microsoft.PowerShell.Utility\Write-Host 'Cannot write to stream, client disconnected' -ForegroundColor Yellow
                        break
                    }
                }
                catch [System.ObjectDisposedException] {
                    Microsoft.PowerShell.Utility\Write-Host 'SSE connection disposed by client' -ForegroundColor Yellow
                    break
                }
                catch [System.Net.HttpListenerException] {
                    Microsoft.PowerShell.Utility\Write-Host "SSE connection closed by client: $($_.Exception.Message)" -ForegroundColor Yellow
                    break
                }
                catch {
                    Microsoft.PowerShell.Utility\Write-Host "SSE connection error: $($_.Exception.Message)" -ForegroundColor Yellow
                    break
                }
            }
        }
        catch {
            Microsoft.PowerShell.Utility\Write-Error "SSE connection error: $($_.Exception.Message)"
        }
        finally {
            try {
                if ($Response -and -not $Response.OutputStream.CanWrite) {
                    $Response.Close()
                }
            }
            catch {
                # Ignore close errors
            }
        }
    }

    function HandleGenXdevMCPServerMCPRequest {
        param(
            [object]$Request,
            [hashtable[]]$Functions,
            [GenXdev.Helpers.ExposedCmdletDefinition[]]$ExposedCmdLets,
            [string[]]$NoConfirmationToolFunctionNames,
            [int]$MaxOutputLength = 75000
        )

        try {
            if ($Request.method -like 'notifications/*') {
                return ''
            }

            # Handle different MCP methods
            switch ($Request.method) {
                'initialize' {
                    $supportedProtocolVersions = @(
                        '2025-06-18',
                        '2025-03-26',
                        '2024-11-05'
                    )
                    $negotiatedProtocolVersion = (
                        $supportedProtocolVersions -contains
                        $Request.params.protocolVersion
                    ) ? $Request.params.protocolVersion : $supportedProtocolVersions[0]

                    $response = @{
                        jsonrpc = '2.0'
                        id      = $Request.id
                        result  = @{
                            protocolVersion = $negotiatedProtocolVersion
                            capabilities    = @{
                                tools = @{
                                    listChanged = $true
                                }
                            }
                            serverInfo      = @{
                                name    = 'GenXdev-PowerShell-MCP-Server'
                                version = '3.38.0'
                            }
                        }
                    }
                    return $response | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10 -Compress -ErrorAction SilentlyContinue
                }
                'tools/list' {
                    $tools = @()
                    foreach ($func in $Functions) {
                        $tool = @{
                            name        = $func.function.name
                            description = $func.function.description
                            inputSchema = @{
                                type       = 'object'
                                properties = $func.function.parameters.properties
                                required   = $func.function.parameters.required
                            }
                        }
                        $tools += $tool
                    }

                    $response = @{
                        jsonrpc = '2.0'
                        id      = $Request.id
                        result  = @{
                            tools = $tools
                        }
                    }
                    return $response | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10 -Compress
                }
                'tools/call' {
                    if (-not $Request.params -or -not $Request.params.name) {
                        throw 'Invalid request: missing tool name'
                    }

                    $toolName = $Request.params.name
                    $arguments = $Request.params.arguments

                    Microsoft.PowerShell.Utility\Write-Host "    Executing tool: $toolName" -ForegroundColor Yellow
                    if ($arguments) {
                        Microsoft.PowerShell.Utility\Write-Host "    With arguments: $($arguments | Microsoft.PowerShell.Utility\ConvertTo-Json -Compress)" -ForegroundColor DarkGray
                    }

                    # Create tool call object
                    $toolCall = @{
                        function = @{
                            name      = $toolName
                            arguments = if ($arguments) { ($arguments | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10 -Compress) } else { '{}' }
                        }
                    }                    # Execute the tool call with defensive error handling to prevent prompts
                    try {
                        # Temporarily redirect stdin to prevent any prompts
                        $originalIn = [Console]::In
                        Microsoft.PowerShell.Management\Push-Location $psRootPath
                        try {
                            $null = [Console]::SetIn([System.IO.TextReader]::Null)

                            # Execute the tool call directly (no jobs to avoid serialization issues)
                            $invocationResult = GenXdev\Invoke-CommandFromToolCall `
                                -ToolCall:$toolCall `
                                -Functions:$Functions `
                                -ExposedCmdLets:$ExposedCmdLets `
                                -NoConfirmationToolFunctionNames:$NoConfirmationToolFunctionNames |
                                Microsoft.PowerShell.Utility\Select-Object -First 1
                        }
                        finally {
                            Microsoft.PowerShell.Management\Pop-Location
                            # Always restore original stdin
                            [Console]::SetIn($originalIn)
                        }

                        if (-not $invocationResult) {
                            throw 'Tool execution failed to return result'
                        }
                    }
                    catch {
                        # If tool execution fails, return error instead of prompting
                        Microsoft.PowerShell.Utility\Write-Host "    Tool execution failed: $($_.Exception.Message)" -ForegroundColor Red
                        $response = @{
                            jsonrpc = '2.0'
                            id      = $Request.id
                            error   = @{
                                code    = -32603
                                message = "Tool execution failed: $($_.Exception.Message)"
                            }
                        }
                        return $response | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10 -Compress
                    }

                    if ($invocationResult.CommandExposed) {
                        # Check if the cmdlet is configured to return text only
                        $isTextOnlyOutput = $invocationResult.ExposedCmdLet -and $invocationResult.ExposedCmdLet.OutputText -eq $true

                        # Process output
                        if ($isTextOnlyOutput) {
                            # For text-only output, convert everything to string first using Out-String
                            $outputText = "$(($invocationResult.Output | Microsoft.PowerShell.Utility\Out-String))".Trim()
                        }
                        else {
                            # For structured output, preserve object types but convert non-strings to text
                            $outputText = "$($invocationResult.Output | Microsoft.PowerShell.Core\ForEach-Object {
                                if ($_ -is [string]) {
                                    $_
                                } else {
                                    $_ | Microsoft.PowerShell.Utility\Out-String
                                }
                            })".Trim()
                        }

                        # For text-only output, respect MaxOutputLength and don't serialize to JSON
                        if ($isTextOnlyOutput) {
                            # Trim output if it exceeds MaxOutputLength
                            if ($outputText.Length -gt $MaxOutputLength) {
                                $originalLength = $outputText.Length
                                $trimMessage = "TRIMMED OUTPUT (check parameter use!) invalid json on purpose, AI Agent: don't retry same function without check parameters! >>"
                                $maxContentLength = $MaxOutputLength - $trimMessage.Length
                                $outputText = $trimMessage + $outputText.Substring(0, $maxContentLength)
                                Microsoft.PowerShell.Utility\Write-Verbose "Tool '$toolName' output was trimmed from $originalLength to $MaxOutputLength characters"
                            }

                            # If output is still empty, provide more informative message
                            if ([string]::IsNullOrWhiteSpace($outputText)) {
                                $outputText = "Command '$toolName' executed successfully but produced no output."
                            }

                            Microsoft.PowerShell.Utility\Write-Host "    Tool output ($($outputText.Length) chars):" -ForegroundColor Green
                            Microsoft.PowerShell.Utility\Write-Verbose "Full tool output:`n$outputText"
                            if ($outputText.Length -lt 200) {
                                Microsoft.PowerShell.Utility\Write-Host "$outputText" -ForegroundColor DarkCyan
                            }
                            else {
                                Microsoft.PowerShell.Utility\Write-Host "First 100 chars: $($outputText.Substring(0, 100))..." -ForegroundColor DarkCyan
                                Microsoft.PowerShell.Utility\Write-Host 'Use -Verbose to see full output' -ForegroundColor DarkGray
                            }

                            $response = @{
                                jsonrpc = '2.0'
                                id      = $Request.id
                                result  = @{
                                    content = @(
                                        @{
                                            type = 'text'
                                            text = $outputText
                                        }
                                    )
                                }
                            }
                        }
                        else {
                            # For non-text output, serialize to JSON with length limiting
                            # If output is still empty, provide more informative message
                            if ([string]::IsNullOrWhiteSpace($outputText)) {
                                $outputText = "Command '$toolName' executed successfully but produced no output."
                            }

                            Microsoft.PowerShell.Utility\Write-Host "    Tool output ($($outputText.Length) chars):" -ForegroundColor Green
                            Microsoft.PowerShell.Utility\Write-Verbose "Full tool output:`n$outputText"
                            if ($outputText.Length -lt 200) {
                                Microsoft.PowerShell.Utility\Write-Host "$outputText" -ForegroundColor DarkCyan
                            }
                            else {
                                Microsoft.PowerShell.Utility\Write-Host "First 100 chars: $($outputText.Substring(0, 100))..." -ForegroundColor DarkCyan
                                Microsoft.PowerShell.Utility\Write-Host 'Use -Verbose to see full output' -ForegroundColor DarkGray
                            }

                            # Try to return structured data as JSON text with smart depth reduction
                            try {
                                # Start with the specified depth and progressively reduce if too long
                                $targetDepth = $invocationResult.ExposedCmdLet.JsonDepth ?? 10
                                $parsedOutput = $null
                                $finalDepth = $targetDepth

                                # The invoker already serialized json output, so re-encoding that
                                # string would escape the whole payload a second time
                                if ($invocationResult.Output -is [string]) {

                                    $parsedOutput = $invocationResult.Output
                                    $foundValidDepth = $parsedOutput.Length -le $MaxOutputLength
                                }
                                else {

                                    # Try progressively smaller depths until it fits or we reach minimum depth of 2
                                    $foundValidDepth = $false
                                    while ($finalDepth -ge 2) {
                                        $parsedOutput = $invocationResult.Output | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth $finalDepth -Compress

                                        if (-not [string]::IsNullOrWhiteSpace($parsedOutput) -and $parsedOutput.Length -le $MaxOutputLength) {
                                            # Success! It fits at this depth
                                            $foundValidDepth = $true
                                            if ($finalDepth -lt $targetDepth) {
                                                Microsoft.PowerShell.Utility\Write-Verbose "Tool '$toolName' JSON output reduced from depth $targetDepth to $finalDepth to fit $MaxOutputLength character limit"
                                            }
                                            break
                                        }

                                        $finalDepth--
                                    }
                                }

                                # Nothing serialized. ConvertTo-Json emits no output at all for a null or
                                # empty pipeline, so a command that returned no rows - or that failed -
                                # would otherwise be answered with a null text. Report what the invocation
                                # collected, which is where a thrown exception lands, before the plain text.
                                if ([string]::IsNullOrWhiteSpace($parsedOutput)) {

                                    $diagnostics = @(
                                        $invocationResult.Error
                                        @($invocationResult.Errors)
                                    ) | Microsoft.PowerShell.Core\Where-Object { $_ }

                                    $parsedOutput = if ($diagnostics.Count -gt 0) {
                                        ($diagnostics | Microsoft.PowerShell.Utility\Out-String).Trim()
                                    }
                                    else {
                                        $outputText
                                    }

                                    $foundValidDepth = $true
                                }

                                # If we found a depth that works, use it
                                if ($foundValidDepth) {

                                    $response = @{
                                        jsonrpc = '2.0'
                                        id      = $Request.id
                                        result  = @{
                                            content = @(
                                                @{
                                                    type = 'text'
                                                    text = $parsedOutput
                                                }
                                            )
                                        }
                                    }
                                }
                                else {
                                    # Even at depth 2 it's too long, so trim it
                                    $originalLength = $parsedOutput.Length
                                    $trimMessage = "TRIMMED JSON OUTPUT (reduced to depth $finalDepth, still too large!) incomplete json data, AI Agent: don't retry same function without checking parameters! >>"
                                    $maxContentLength = $MaxOutputLength - $trimMessage.Length
                                    $trimmedJson = $trimMessage + $parsedOutput.Substring(0, $maxContentLength)
                                    Microsoft.PowerShell.Utility\Write-Verbose "Tool '$toolName' JSON output was reduced to minimum depth $finalDepth and trimmed from $originalLength to $MaxOutputLength characters"

                                    $response = @{
                                        jsonrpc = '2.0'
                                        id      = $Request.id
                                        result  = @{
                                            content = @(
                                                @{
                                                    type = 'text'
                                                    text = $trimmedJson
                                                }
                                            )
                                        }
                                    }
                                }
                            }
                            catch {
                                # If JSON conversion fails, fall back to text with trimming
                                if ($outputText.Length -gt $MaxOutputLength) {
                                    $originalLength = $outputText.Length
                                    $trimMessage = "TRIMMED OUTPUT (check parameter use!) invalid json on purpose, AI Agent: don't retry same function without check parameters! >>"
                                    $maxContentLength = $MaxOutputLength - $trimMessage.Length
                                    $outputText = $trimMessage + $outputText.Substring(0, $maxContentLength)
                                    Microsoft.PowerShell.Utility\Write-Verbose "Tool '$toolName' fallback output was trimmed from $originalLength to $MaxOutputLength characters"
                                }

                                $response = @{
                                    jsonrpc = '2.0'
                                    id      = $Request.id
                                    result  = @{
                                        content = @(
                                            @{
                                                type = 'text'
                                                text = $outputText
                                            }
                                        )
                                    }
                                }
                            }
                        }
                    }
                    else {
                        Microsoft.PowerShell.Utility\Write-Host "    Tool execution failed: $($invocationResult.Reason)" -ForegroundColor Red
                        $response = @{
                            jsonrpc = '2.0'
                            id      = $Request.id
                            error   = @{
                                code    = -32603
                                message = "Tool execution failed: $($invocationResult.Reason)"
                            }
                        }
                    }

                    return $response | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10 -Compress
                }
                default {
                    $response = @{
                        jsonrpc = '2.0'
                        id      = $Request.id
                        error   = @{
                            code    = -32601
                            message = "Method not found: $($Request.method)"
                        }
                    }
                    return $response | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10 -Compress
                }
            }
        }
        catch {
            $errorResponse = @{
                jsonrpc = '2.0'
                id      = $Request.id
                error   = @{
                    code    = -32603
                    message = "Internal error: $($_.Exception.Message)"
                }
            }
            return $errorResponse | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10 -Compress
        }
        finally {
            #  GenXdev\Send-Key @("^{PAGEDOWN}", "^``")
            # Consume injected keys so they don't exit the server loop
            # (the outer while loop checks -not [Console]::KeyAvailable)
        }
    }

    function HandleGenXdevMCPServerListToolsRequest {
        param(
            [hashtable[]]$Functions
        )

        $tools = @()
        foreach ($func in $Functions) {
            $tool = @{
                name        = $func.function.name
                description = $func.function.description
                inputSchema = @{
                    type       = 'object'
                    properties = $func.function.parameters.properties
                    required   = $func.function.parameters.required
                }
            }
            $tools += $tool
        }

        $response = @{
            tools = $tools
        }

        return $response | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10
    }

    function HandleGenXdevMCPServerToolRequest {
        param(
            [object]$Request,
            [hashtable[]]$Functions,
            [GenXdev.Helpers.ExposedCmdletDefinition[]]$ExposedCmdLets,
            [string[]]$NoConfirmationToolFunctionNames,
            [int]$MaxOutputLength = 75000
        )

        try {
            # Validate request structure
            if (-not $Request.params -or -not $Request.params.name) {
                throw 'Invalid request: missing tool name'
            }

            $toolName = $Request.params.name
            $arguments = $Request.params.arguments

            # Create tool call object in the exact same format as Invoke-LLMQuery
            # Arguments should be a JSON string, not a PowerShell object
            $toolCall = @{
                function = @{
                    name      = $toolName
                    arguments = if ($arguments) { ($arguments | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10) } else { '{}' }
                }
            }            # Execute the tool call with defensive error handling to prevent prompts
            try {
                # Temporarily redirect stdin to prevent any prompts
                $originalIn = [Console]::In
                try {
                    $null = [Console]::SetIn([System.IO.TextReader]::Null)

                    # Execute the tool call directly (no jobs to avoid serialization issues)
                    $invocationResult = GenXdev\Invoke-CommandFromToolCall `
                        -ToolCall:$toolCall `
                        -Functions:$Functions `
                        -ExposedCmdLets:$ExposedCmdLets `
                        -NoConfirmationToolFunctionNames:$NoConfirmationToolFunctionNames |
                        Microsoft.PowerShell.Utility\Select-Object -First 1
                }
                finally {
                    # Always restore original stdin
                    [Console]::SetIn($originalIn)
                }

                if (-not $invocationResult) {
                    throw 'Tool execution failed to return result'
                }
            }
            catch {
                # If tool execution fails, return error instead of prompting
                $response = @{
                    content = @(
                        @{
                            type = 'text'
                            text = "Error executing tool '$toolName': $($_.Exception.Message)"
                        }
                    )
                    isError = $true
                }
                return $response | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10
            }

            if ($invocationResult.CommandExposed) {
                # Check if the cmdlet is configured to return text only
                $isTextOnlyOutput = $invocationResult.ExposedCmdLet -and $invocationResult.ExposedCmdLet.OutputText -eq $true

                # Process output exactly like Invoke-LLMQuery does (line 1560)
                if ($isTextOnlyOutput) {
                    # For text-only output, convert everything to string first using Out-String
                    $outputText = "$($invocationResult.Output | Microsoft.PowerShell.Utility\Out-String)".Trim()
                }
                else {
                    # For structured output, preserve object types but convert non-strings to text
                    $outputText = "$($invocationResult.Output | Microsoft.PowerShell.Core\ForEach-Object {
                        if ($_ -is [string]) {
                            $_
                        } else {
                            $_ | Microsoft.PowerShell.Utility\Out-String
                        }
                    })".Trim()
                }

                # For text-only output, respect MaxOutputLength and don't serialize to JSON
                if ($isTextOnlyOutput) {
                    # Trim output if it exceeds MaxOutputLength
                    if ($outputText.Length -gt $MaxOutputLength) {
                        $originalLength = $outputText.Length
                        $trimMessage = "TRIMMED OUTPUT (check parameter use!) invalid json on purpose, AI Agent: don't retry same function without check parameters! >>"
                        $maxContentLength = $MaxOutputLength - $trimMessage.Length
                        $outputText = $trimMessage + $outputText.Substring(0, $maxContentLength)
                        Microsoft.PowerShell.Utility\Write-Verbose "Tool '$toolName' output was trimmed from $originalLength to $MaxOutputLength characters"
                    }

                    # If output is still empty, provide more informative message
                    if ([string]::IsNullOrWhiteSpace($outputText)) {
                        $outputText = "Command '$toolName' executed successfully but produced no output."
                    }

                    $response = @{
                        content = @(
                            @{
                                type = 'text'
                                text = $outputText
                            }
                        )
                    }
                }
                else {
                    # For non-text output, serialize to JSON with length limiting
                    # If output is still empty, provide more informative message
                    if ([string]::IsNullOrWhiteSpace($outputText)) {
                        $outputText = "Command '$toolName' executed successfully but produced no output."
                    }

                    # Try to return structured data as JSON text with smart depth reduction
                    try {
                        # Start with the specified depth and progressively reduce if too long
                        $targetDepth = $invocationResult.ExposedCmdLet.JsonDepth ?? 10
                        $parsedOutput = $null
                        $finalDepth = $targetDepth

                        # The invoker already serialized json output, so re-encoding that
                        # string would escape the whole payload a second time
                        if ($invocationResult.Output -is [string]) {

                            $parsedOutput = $invocationResult.Output
                            $foundValidDepth = $parsedOutput.Length -le $MaxOutputLength
                        }
                        else {

                            # Try progressively smaller depths until it fits or we reach minimum depth of 2
                            $foundValidDepth = $false
                            while ($finalDepth -ge 2) {
                                $parsedOutput = $invocationResult.Output | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth $finalDepth -Compress

                                if (-not [string]::IsNullOrWhiteSpace($parsedOutput) -and $parsedOutput.Length -le $MaxOutputLength) {
                                    # Success! It fits at this depth
                                    $foundValidDepth = $true
                                    if ($finalDepth -lt $targetDepth) {
                                        Microsoft.PowerShell.Utility\Write-Verbose "Tool '$toolName' JSON output reduced from depth $targetDepth to $finalDepth to fit $MaxOutputLength character limit"
                                    }
                                    break
                                }

                                $finalDepth--
                            }
                        }

                        # Nothing serialized. ConvertTo-Json emits no output at all for a null or
                        # empty pipeline, so a command that returned no rows - or that failed -
                        # would otherwise be answered with a null text. Report what the invocation
                        # collected, which is where a thrown exception lands, before the plain text.
                        if ([string]::IsNullOrWhiteSpace($parsedOutput)) {

                            $diagnostics = @(
                                $invocationResult.Error
                                @($invocationResult.Errors)
                            ) | Microsoft.PowerShell.Core\Where-Object { $_ }

                            $parsedOutput = if ($diagnostics.Count -gt 0) {
                                ($diagnostics | Microsoft.PowerShell.Utility\Out-String).Trim()
                            }
                            else {
                                $outputText
                            }

                            $foundValidDepth = $true
                        }

                        # If we found a depth that works, use it
                        if ($foundValidDepth) {

                            $response = @{
                                content = @(
                                    @{
                                        type = 'text'
                                        text = $parsedOutput
                                    }
                                )
                            }
                        }
                        else {
                            # Even at depth 2 it's too long, so trim it
                            $originalLength = $parsedOutput.Length
                            $trimMessage = "TRIMMED JSON OUTPUT (reduced to depth $finalDepth, still too large!) incomplete json data, AI Agent: don't retry same function without checking parameters! >>"
                            $maxContentLength = $MaxOutputLength - $trimMessage.Length
                            $trimmedJson = $trimMessage + $parsedOutput.Substring(0, $maxContentLength)
                            Microsoft.PowerShell.Utility\Write-Verbose "Tool '$toolName' JSON output was reduced to minimum depth $finalDepth and trimmed from $originalLength to $MaxOutputLength characters"

                            $response = @{
                                content = @(
                                    @{
                                        type = 'text'
                                        text = $trimmedJson
                                    }
                                )
                            }
                        }
                    }
                    catch {
                        # If JSON conversion fails, fall back to text with trimming
                        if ($outputText.Length -gt $MaxOutputLength) {
                            $originalLength = $outputText.Length
                            $trimMessage = "TRIMMED OUTPUT (check parameter use!) invalid json on purpose, AI Agent: don't retry same function without check parameters! >>"
                            $maxContentLength = $MaxOutputLength - $trimMessage.Length
                            $outputText = $trimMessage + $outputText.Substring(0, $maxContentLength)
                            Microsoft.PowerShell.Utility\Write-Verbose "Tool '$toolName' fallback output was trimmed from $originalLength to $MaxOutputLength characters"
                        }

                        $response = @{
                            content = @(
                                @{
                                    type = 'text'
                                    text = $outputText
                                }
                            )
                        }
                    }
                }
            }
            else {
                $response = @{
                    content = @(
                        @{
                            type = 'text'
                            text = "Error: $($invocationResult.Reason)"
                        }
                    )
                    isError = $true
                }
            }

            return $response | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10
        }
        catch {
            $errorResponse = @{
                content = @(
                    @{
                        type = 'text'
                        text = "Error executing tool: $($_.Exception.Message)"
                    }
                )
                isError = $true
            }
            return $errorResponse | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10
        }
    }

    function HandleGenXdevMCPServerStdioTransport {
        param(
            [System.IO.TextWriter]$ProtocolOut,
            [GenXdev.Helpers.ExposedCmdletDefinition[]]$ExposedCmdLets,
            [string[]]$NoConfirmationToolFunctionNames,
            [int]$MaxOutputLength = 75000
        )

        $protocolIn = [System.Console]::In
        $functions = $null

        Microsoft.PowerShell.Utility\Write-Host 'Serving the Model Context Protocol on stdin/stdout.' -ForegroundColor Green
        Microsoft.PowerShell.Utility\Write-Host 'No port is opened and no bearer token is consulted: the client that launched this process is the only caller.' -ForegroundColor Gray
        Microsoft.PowerShell.Utility\Write-Host 'Everything printed below is cmdlet output on its way to the client log.' -ForegroundColor DarkGray

        try {
            while ($true) {
                $requestLine = $protocolIn.ReadLine()

                if ($null -eq $requestLine) {
                    Microsoft.PowerShell.Utility\Write-Host 'Client closed the connection, stopping.' -ForegroundColor Yellow
                    return
                }

                if ([string]::IsNullOrWhiteSpace($requestLine)) {
                    continue
                }

                try {
                    $jsonRequest = $requestLine |
                        Microsoft.PowerShell.Utility\ConvertFrom-Json
                }
                catch {
                    Microsoft.PowerShell.Utility\Write-Warning "Discarding unparsable request: $($_.Exception.Message)"
                    continue
                }

                # Build the schemas on the first request that needs them,
                # never before the initialize handshake.
                if ($null -eq $functions -and
                    $jsonRequest.method -in @('tools/list', 'tools/call')) {
                    $functions = GenXdev\ConvertTo-LLMOpenAIApiFunctionDefinition `
                        -ExposedCmdLets $ExposedCmdLets
                }

                $responseJson = HandleGenXdevMCPServerMCPRequest `
                    -Request $jsonRequest `
                    -Functions $functions `
                    -ExposedCmdLets $ExposedCmdLets `
                    -NoConfirmationToolFunctionNames $NoConfirmationToolFunctionNames `
                    -MaxOutputLength $MaxOutputLength

                if ([string]::IsNullOrWhiteSpace($responseJson)) {
                    continue
                }

                $ProtocolOut.WriteLine($responseJson)
                $ProtocolOut.Flush()
            }
        }
        finally {
            [System.Console]::SetOut($ProtocolOut)
        }
    }

    # Default exposed cmdlets if none provided
    if ($ExposedCmdLets.Count -eq 0) {
        $ExposedCmdLets = @(

            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Start-TextToSpeech'
                Description                          = "Allows you to speak to the user"
                AllowedParams                        = @(
                    'Lines'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                OutputText                           = $true
                JsonDepth                            = 5
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Stop-TextToSpeech'
                Description                          = "Stops queued TTS invocations right away"
                AllowedParams                        = @()
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                OutputText                           = $true
                JsonDepth                            = 5
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Get-GenXDevCmdlet'
                Description                          = "Gets GenXdev PowerShell modules with their cmdlets and aliases, allow it to take a few seconds or more. Don't invoke this function without parameters, that would be too much data. Wildcards allowed like * and ?"
                AllowedParams                        = @(
                    'CmdletName=string',
                    'ModuleName=string',
                    'DefinitionMatches=string',
                    'ExactMatch',
                    'OnlyReturnModuleNames'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @(@{Name = 'IncludeScripts'; Value = $true })
                OutputText                           = $false
                JsonDepth                            = 5
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Import-GenXdevModules'
                Description                          = 'Refreshes the MCP Server''s modules (ONLY) Not those in your own PWSH session, invoke reloadgenxdev in there directly to refresh after you made changes.'
                AllowedParams                        = @(
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Get-Help'
                Description                          = 'Gets help information for PowerShell commands. Use to understand cmdlet syntax, parameters, and examples for GenXdev functions.'
                AllowedParams                        = @(
                    'Name=string'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @(@{
                        Name  = 'Full'
                        Value = $true
                    })
                JsonDepth                            = 4
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Add-TodoLineToREADME'
                Description                          = 'Adds a TODO item to the README.md file in the current project. Great for tracking development tasks and project management.'
                AllowedParams                        = @(
                    'Line=string', 'Done'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Add-IssueLineToREADME'
                Description                          = 'Adds an issue or bug report to the README.md file in the current project. Useful for tracking bugs and problems.'
                AllowedParams                        = @(
                    'Line=string', 'Done'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Add-FeatureLineToREADME'
                Description                          = 'Adds a feature request or enhancement to the README.md file in the current project. Great for tracking feature development.'
                AllowedParams                        = @(
                    'Line=string', 'Done'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Add-IdeaLineToREADME'
                Description                          = 'Adds a idea for a future feature to the README.md file in the current project. Great for tracking feature development.'
                AllowedParams                        = @(
                    'Line=string', 'Done'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Add-ReleaseNoteLineToREADME'
                Description                          = 'Adds a releasenote to the README.md file in the current project. Great for tracking feature development.'
                AllowedParams                        = @(
                    'Line=string'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Get-Todoos'
                Description                          = 'Displays todo items for this GenXdev Powershell solution.'
                AllowedParams                        = @(
                    'OnlyCompleted', 'ExcludeCompleted', 'First'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Get-Issues'
                Description                          = 'Displays issues to fix for this GenXdev Powershell solution.'
                AllowedParams                        = @(
                    'OnlyCompleted', 'ExcludeCompleted', 'First'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Get-Ideas'
                Description                          = 'Displays ideas to realize for this GenXdev Powershell solution.'
                AllowedParams                        = @(
                    'OnlyCompleted', 'ExcludeCompleted', 'First'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 2
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Get-GitChangedFiles'
                Description                          = 'Gets files that have been changed in a Git repository. Essential for code review, commit preparation, and change tracking.'
                AllowedParams                        = @(

                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 3
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Assert-GenXdevTest'
                Description                          = 'Executes unit tests for GenXdev modules, sub-modules, cmdlets, or cmdlets which sourcode that match a certain string'
                AllowedParams                        = @(
                    "CmdletName=string",
                    "ModuleName=string",
                    "DefinitionMatches=string",
                    "ExactMatch",
                    "SkipPSAnalyzerTests",
                    "SkipPesterTests"
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                JsonDepth                            = 3
                OutputText                           = $true
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Find-Item'
                Description                          = 'Fast multi-threaded file search for this GenXdev PowerShell solution'
                AllowedParams                        = @(
                    'Name=string',
                    'Content=string',
                    'ModifiedAfter=string',
                    'ModifiedBefore=string',
                    'Exclude=string',
                    'NoRecurse',
                    'CaseSensitive',
                    'SimpleMatch',
                    'Category'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @(
                    @{
                        Name  = 'Root'
                        Value = @((GenXdev\Get-PowerShellRoot))
                    },
                    @{
                        Name  = 'NoLinks'
                        Value = $true
                    },
                    @{
                        Name  = 'Quiet'
                        Value = $true
                    },
                    @{
                        Name  = 'LimitToRoot'
                        Value = $true
                    }
                )
                OutputText                           = $true
                JsonDepth                            = 2
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Open-PlayWrightBrowser'
                Description                          = "Launches a Playwright browser that keeps running for later tool calls, or reuses the one already open. BrowserType must be exactly one of ChromeNormal, EdgeNormal, ChromiumNormal, ChromiumPlaywright, FirefoxPlaywright, WebKitPlaywright - any other value throws. On a slow machine allow 10 to 30 seconds before the first navigation. SessionOnly, ClearSession and SkipSession decide whether the browser profile and its logins persist between runs."
                AllowedParams                        = @(
                    'BrowserType=string',
                    'Headless',
                    'Width',
                    'Height'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                OutputText                           = $true
                JsonDepth                            = 2
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Select-WebbrowserTab'
                Description                          = "Selects a Playwright tab by Id (its index) or by Name, and every later browser tool call acts on that tab. One of the two has to be given: the tool layer enforces Name, which is mandatory in one of the cmdlet's parameter sets, so a call without either is refused."
                AllowedParams                        = @(
                    'Id',
                    'Name=string'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                OutputText                           = $true
                JsonDepth                            = 2
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Set-WebbrowserTabLocation'
                Description                          = "Navigates the selected Playwright tab to a URL. NoAutoSelectTab stops it from switching to another tab first."
                AllowedParams                        = @(
                    'Url=string',
                    'NoAutoSelectTab'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                OutputText                           = $true
                JsonDepth                            = 2
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Invoke-WebbrowserEvaluation'
                Description                          = "Executes JavaScript in the selected Playwright tab and returns the script's value as JSON. It awaits promises, so an expression that resolves a promise reports the resolved value, and it can read IndexedDB, localStorage and sessionStorage of the page. Pass one script and return one value: only the first output object reaches the client, so wrap results in JSON.stringify(...) when you need structure. The script may be inline code, a file path, or a URL."
                AllowedParams                        = @(
                    'Scripts',
                    'NoAutoSelectTab'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                OutputText                           = $false
                JsonDepth                            = 10
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Get-WebbrowserTabDomNodes'
                Description                          = "Returns the DOM nodes matching a CSS selector in the selected Playwright tab, as JSON. ModifyScript optionally transforms the matched nodes before they are returned."
                AllowedParams                        = @(
                    'QuerySelector',
                    'ModifyScript=string',
                    'NoAutoSelectTab'
                )
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @()
                OutputText                           = $false
                JsonDepth                            = 5
                Confirm                              = $false
            },
            [GenXdev.Helpers.ExposedCmdletDefinition]@{
                Name                                 = 'Close-Webbrowser'
                Description                          = "Closes the Playwright browser this server opened. It is pinned to -PlayWright, so it cannot be aimed at a real Chrome or Edge window, and it never closes background processes."
                AllowedParams                        = @()
                DontShowDuringConfirmationParamNames = @()
                ForcedParams                         = @(
                    @{
                        Name  = 'PlayWright'
                        Value = $true
                    }
                )
                OutputText                           = $true
                JsonDepth                            = 2
                Confirm                              = $false
            }
        )
    }

    if ($Stdio -and -not [string]::IsNullOrEmpty($Token)) {
        throw 'The stdio transport is reachable only by the process that started this server, so -Token has no meaning with -Stdio.'
    }

    if ($StopExisting) {
        if ($PSCmdlet.ShouldProcess("MCP Server on port $Port", "Stop existing server")) {
            GenXdev\Stop-GenXdevMCPServer -Port $Port
        }
    }

    if ($PSCmdlet.ShouldProcess("MCP Server on port $Port", "Start server")) {
        $protocolOut = [System.Console]::Out
        if ($Stdio) {
            [System.Console]::SetOut([System.Console]::Error)
        }

        $transportDescription = $Stdio ? 'stdio' : "http://localhost:$Port"
        Microsoft.PowerShell.Utility\Write-Host "Starting GenXdev MCP server on $transportDescription..." -ForegroundColor Green
        Microsoft.PowerShell.Utility\Write-Host "Exposed cmdlets: $($ExposedCmdLets.Name -join ', ')" -ForegroundColor Cyan
        Microsoft.PowerShell.Utility\Write-Host "Max output length: $MaxOutputLength characters ($([math]::Round($MaxOutputLength / 1024, 1))KB)" -ForegroundColor Cyan

        $authToken = $null
        $listener = $null

        if (-not $Stdio) {
            # token precedence: -Token, then the DPAPI protected token file, then the
            # GENXDEV_MCP_TOKEN environment variable
            $authToken = $Token
            if ([string]::IsNullOrEmpty($authToken)) {
                $authToken = GenXdev\Get-GenXdevMCPToken
            }
            if (-not [string]::IsNullOrEmpty($authToken)) {
                Microsoft.PowerShell.Utility\Write-Host "Authentication: Bearer token configured (required for every request, localhost included)" -ForegroundColor Yellow
            }
            else {
                Microsoft.PowerShell.Utility\Write-Host "Authentication: No token configured (open access - set GENXDEV_MCP_TOKEN environment variable to secure)" -ForegroundColor Red
            }

            # Create the HTTP listener and bind the port before the tool definitions
            # are built.  http.sys queues requests from the moment the port is bound,
            # so a client probing the port right after launch waits for the schemas
            # instead of being refused while they are still being built.
            $listener = Microsoft.PowerShell.Utility\New-Object System.Net.HttpListener
            $listener.Prefixes.Add("http://localhost:$Port/")

            while ($true) {
                try {
                    $listener.Start()
                    break
                }
                catch {
                    Microsoft.PowerShell.Utility\Write-Verbose "Failed to start server: $($_.Exception.Message)"
                    Microsoft.PowerShell.Utility\Start-Sleep 2
                }
            }
        }

        # The stdio transport builds the tool schemas after the initialize
        # handshake, so a client never waits for schemas before its first
        # answer.
        if ($Stdio) {
            HandleGenXdevMCPServerStdioTransport `
                -ProtocolOut $protocolOut `
                -ExposedCmdLets $ExposedCmdLets `
                -NoConfirmationToolFunctionNames $NoConfirmationToolFunctionNames `
                -MaxOutputLength $MaxOutputLength
            return
        }

        # Convert cmdlets to function definitions.  Failing here must not leave
        # the port bound with nothing accepting on it.
        try {
            $functions = GenXdev\ConvertTo-LLMOpenAIApiFunctionDefinition -ExposedCmdLets $ExposedCmdLets
        }
        catch {
            if ($listener) {
                try { $listener.Stop() } catch { }
                try { $listener.Close() } catch { }
            }
            throw
        }

        Microsoft.PowerShell.Utility\Write-Host "Server started successfully at http://localhost:$Port" -ForegroundColor Green
        Microsoft.PowerShell.Utility\Write-Host 'Available endpoints:' -ForegroundColor Yellow
        Microsoft.PowerShell.Utility\Write-Host '  GET /mcp - List tools (normal HTTP)' -ForegroundColor Gray
        Microsoft.PowerShell.Utility\Write-Host '  POST /mcp - MCP HTTP transport (VS Code)' -ForegroundColor Gray
        Microsoft.PowerShell.Utility\Write-Host '  GET|POST /mcp/list-tools - List available tools' -ForegroundColor Gray
        Microsoft.PowerShell.Utility\Write-Host '  POST /mcp/call-tool - Execute a tool' -ForegroundColor Gray
        Microsoft.PowerShell.Utility\Write-Host '  GET /sse - SSE connection for legacy transport' -ForegroundColor Gray
        Microsoft.PowerShell.Utility\Write-Host '  POST /messages - Legacy SSE transport POST endpoint' -ForegroundColor Gray
        Microsoft.PowerShell.Utility\Write-Host 'Press Ctrl+C to stop the server' -ForegroundColor Yellow
        # Store server info in script scope for stop function
        $script:GenXdevMCPServer = @{
            Listener                        = $listener
            Port                            = $Port
            Functions                       = $functions
            ExposedCmdLets                  = $ExposedCmdLets
            NoConfirmationToolFunctionNames = $NoConfirmationToolFunctionNames
            MaxOutputLength                 = $MaxOutputLength
        }

        # Main server loop – infinite, auto-restarts on recoverable errors.
        # Only Ctrl+C (PipelineStoppedException) can stop it.
        while ($true) {
            try {
                # (Re)start if the listener was stopped by a previous
                # error.  Use Stop() (not Close()) so the instance is
                # reusable; Close() is final-shutdown only.
                if (-not $listener.IsListening) {
                    try {
                        $listener.Start()
                        Microsoft.PowerShell.Utility\Write-Host 'Server (re)started successfully.' -ForegroundColor Green
                    }
                    catch {
                        if ($_.Exception.ErrorCode -eq 183) {
                            # Already started – no-op
                        }
                        else { throw }
                    }
                }

                while ($listener.IsListening) {
                    $context = $listener.GetContext()
                    $request = $context.Request
                    $response = $context.Response

                    try {
                        # Add separator line for non-routine requests
                        $isRoutineRequest = ($request.HttpMethod -eq 'GET' -and $request.Url.AbsolutePath -eq '/mcp')
                        if (-not $isRoutineRequest) {
                            Microsoft.PowerShell.Utility\Write-Host '──────────────────────────────────────────────────────────────────────────────────' -ForegroundColor DarkGray
                        }

                        # Set CORS headers - SECURITY: Only allow localhost origins to prevent CSRF attacks
                        $origin = $request.Headers['Origin']
                        $allowedOrigins = @(
                            'http://localhost',
                            'https://localhost',
                            'http://127.0.0.1',
                            'https://127.0.0.1',
                            'http://[::1]',
                            'https://[::1]'
                        )

                        # Check if origin is from localhost/127.0.0.1 (any port)
                        $isAllowedOrigin = $false
                        if ($origin) {
                            foreach ($allowedOrigin in $allowedOrigins) {
                                if ($origin.StartsWith($allowedOrigin)) {
                                    $isAllowedOrigin = $true
                                    break
                                }
                            }
                        }

                        if ($isAllowedOrigin -or -not $origin) {
                            $response.Headers.Add('Access-Control-Allow-Origin', ($origin ? $origin : '*' ))
                            $response.Headers.Add('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
                            $response.Headers.Add('Access-Control-Allow-Headers', 'Content-Type, Authorization')
                        }

                        # Handle preflight requests - only if CORS headers were set (origin allowed)
                        if ($request.HttpMethod -eq 'OPTIONS') {
                            if ($isAllowedOrigin -or -not $origin) {
                                $response.StatusCode = 200
                            }
                            else {
                                $response.StatusCode = 403 # Forbidden for non-localhost origins
                            }
                            $response.Close()
                            continue
                        }

                        # Security check: Block requests from non-localhost origins
                        if ($origin -and -not $isAllowedOrigin) {
                            Microsoft.PowerShell.Utility\Write-Verbose "Blocked request from unauthorized origin: $origin"
                            $response.StatusCode = 403
                            $response.Close()
                            continue
                        }

                        # Security check: Validate Bearer token if configured
                        # A configured token is required for every request, localhost included
                        $isOAuthDiscoveryProbe = $request.Url.AbsolutePath.StartsWith('/.well-known/')
                        $requireToken = -not [string]::IsNullOrEmpty($authToken) -and
                        -not $isOAuthDiscoveryProbe

                        if ($requireToken) {
                            $authHeader = $request.Headers['Authorization']

                                if ([string]::IsNullOrEmpty($authHeader)) {
                                    Microsoft.PowerShell.Utility\Write-Verbose "Missing Authorization header from $($request.RemoteEndPoint.Address)"
                                    $response.StatusCode = 403
                                    $errorJson = @{
                                        error = @{
                                            code    = -32600
                                            message = 'Authentication required: Missing Authorization header'
                                        }
                                    } | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10
                                    $response.ContentType = 'application/json'
                                    $errorBytes = [System.Text.Encoding]::UTF8.GetBytes($errorJson)
                                    $response.ContentLength64 = $errorBytes.Length
                                    $response.OutputStream.Write($errorBytes, 0, $errorBytes.Length)
                                    $response.Close()
                                    continue
                                }

                                if (-not $authHeader.StartsWith('Bearer ', [StringComparison]::OrdinalIgnoreCase)) {
                                    Microsoft.PowerShell.Utility\Write-Verbose "Invalid Authorization header format from $($request.RemoteEndPoint.Address)"
                                    $response.StatusCode = 403
                                    $errorJson = @{
                                        error = @{
                                            code    = -32600
                                            message = 'Authentication required: Invalid Authorization header format (expected Bearer token)'
                                        }
                                    } | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10
                                    $response.ContentType = 'application/json'
                                    $errorBytes = [System.Text.Encoding]::UTF8.GetBytes($errorJson)
                                    $response.ContentLength64 = $errorBytes.Length
                                    $response.OutputStream.Write($errorBytes, 0, $errorBytes.Length)
                                    $response.Close()
                                    continue
                                }

                                $providedToken = $authHeader.Substring(7).Trim()

                                if ($providedToken -ne $authToken) {
                                    Microsoft.PowerShell.Utility\Write-Verbose "Invalid token from $($request.RemoteEndPoint.Address)"
                                    $response.StatusCode = 403
                                    $errorJson = @{
                                        error = @{
                                            code    = -32600
                                            message = 'Authentication failed: Invalid token'
                                        }
                                    } | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10
                                    $response.ContentType = 'application/json'
                                    $errorBytes = [System.Text.Encoding]::UTF8.GetBytes($errorJson)
                                    $response.ContentLength64 = $errorBytes.Length
                                    $response.OutputStream.Write($errorBytes, 0, $errorBytes.Length)
                                    $response.Close()
                                    continue
                                }

                                Microsoft.PowerShell.Utility\Write-Verbose "Successfully authenticated request from $($request.RemoteEndPoint.Address)"
                            }

                        # Read request body
                        $requestBody = ''
                        if ($request.HasEntityBody) {
                            $reader = Microsoft.PowerShell.Utility\New-Object System.IO.StreamReader($request.InputStream)
                            $requestBody = $reader.ReadToEnd()
                            $reader.Close()
                        }

                        # Parse JSON request
                        $jsonRequest = $null
                        if ($requestBody) {
                            try {
                                $jsonRequest = $requestBody | Microsoft.PowerShell.Utility\ConvertFrom-Json
                                # Only log detailed JSON for non-/mcp endpoints
                                if ($request.Url.AbsolutePath -ne '/mcp') {
                                    Microsoft.PowerShell.Utility\Write-Host "Parsed JSON request: $($jsonRequest | Microsoft.PowerShell.Utility\ConvertTo-Json -Compress)" -ForegroundColor Magenta
                                }
                            }
                            catch {
                                Microsoft.PowerShell.Utility\Write-Verbose "Invalid JSON in request: $($_.Exception.Message)"
                                Microsoft.PowerShell.Utility\Write-Host "Raw request body: $requestBody" -ForegroundColor Red
                            }
                        }

                        # Route requests
                        $responseJson = ''
                        $statusCode = 200

                        # Add concise logging (skip routine GET /mcp requests)
                        if (-not $isRoutineRequest) {
                            Microsoft.PowerShell.Utility\Write-Host "Request: $($request.HttpMethod) $($request.Url.AbsolutePath)" -ForegroundColor Cyan
                        }

                        # Normalize path by removing trailing slash for consistent routing
                        $normalizedPath = $request.Url.AbsolutePath.TrimEnd('/')
                        if ([string]::IsNullOrEmpty($normalizedPath)) {
                            $normalizedPath = '/'
                        }

                        switch ($normalizedPath) {
                            '/mcp' {
                                if ($request.HttpMethod -eq 'GET') {
                                    # All GET requests to /mcp return normal HTTP (list tools)
                                    $responseJson = HandleGenXdevMCPServerListToolsRequest -Functions $functions
                                }
                                elseif ($request.HttpMethod -eq 'POST') {
                                    # Handle Streamable HTTP transport
                                    if ($jsonRequest) {
                                        Microsoft.PowerShell.Utility\Write-Host "MCP Request: $($jsonRequest.method)" -ForegroundColor Cyan
                                        if ($jsonRequest.method -eq 'tools/call') {
                                            Microsoft.PowerShell.Utility\Write-Host "  Tool: $($jsonRequest.params.name)" -ForegroundColor Green
                                            if ($jsonRequest.params.arguments) {
                                                Microsoft.PowerShell.Utility\Write-Host "  Arguments: $($jsonRequest.params.arguments | Microsoft.PowerShell.Utility\ConvertTo-Json -Compress)" -ForegroundColor Gray
                                            }
                                        }
                                        $responseJson = HandleGenXdevMCPServerMCPRequest -Request $jsonRequest -Functions $functions -ExposedCmdLets $ExposedCmdLets -NoConfirmationToolFunctionNames $NoConfirmationToolFunctionNames -MaxOutputLength $MaxOutputLength
                                        if ($jsonRequest.method -eq 'tools/call') {
                                            Microsoft.PowerShell.Utility\Write-Host "  Response Length: $($responseJson.Length) chars" -ForegroundColor Gray
                                        }
                                    }
                                    else {
                                        Microsoft.PowerShell.Utility\Write-Error 'No valid JSON request received for POST to /mcp'
                                        $statusCode = 400
                                        $responseJson = @{
                                            error = @{
                                                code    = -32700
                                                message = 'Parse error - Invalid JSON'
                                            }
                                        } | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 50
                                    }
                                }
                                else {
                                    $statusCode = 405
                                    $responseJson = @{
                                        error = @{
                                            code    = -32601
                                            message = 'Method not allowed'
                                        }
                                    } | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 50
                                }
                            }
                            '/mcp/list-tools' {
                                Microsoft.PowerShell.Utility\Write-Host 'Handling list-tools request' -ForegroundColor Cyan
                                $responseJson = HandleGenXdevMCPServerListToolsRequest -Functions $functions
                            }
                            '/sse' {
                                # Dedicated SSE endpoint for legacy transport
                                if ($request.HttpMethod -eq 'GET') {
                                    Microsoft.PowerShell.Utility\Write-Host 'Handling dedicated SSE GET request' -ForegroundColor Yellow
                                    HandleGenXdevMCPServerSSERequest -Request $request -Response $response -Functions $functions
                                    continue # SSE response handles its own connection, continue to next request
                                }
                                else {
                                    $statusCode = 405
                                    $responseJson = @{
                                        error = @{
                                            code    = -32601
                                            message = 'Method not allowed - SSE endpoint only supports GET'
                                        }
                                    } | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 50
                                }
                            }
                            '/mcp/call-tool' {
                                Microsoft.PowerShell.Utility\Write-Host "Tool Call: $($jsonRequest.params.name)" -ForegroundColor Green
                                if ($jsonRequest.params.arguments) {
                                    Microsoft.PowerShell.Utility\Write-Host "Arguments: $($jsonRequest.params.arguments | Microsoft.PowerShell.Utility\ConvertTo-Json -Compress)" -ForegroundColor Gray
                                }
                                $responseJson = HandleGenXdevMCPServerToolRequest -Request $jsonRequest -Functions $functions -ExposedCmdLets $ExposedCmdLets -NoConfirmationToolFunctionNames $NoConfirmationToolFunctionNames -MaxOutputLength $MaxOutputLength
                                Microsoft.PowerShell.Utility\Write-Host "Tool Response Length: $($responseJson.Length) chars" -ForegroundColor Gray
                            }
                            '/messages' {
                                # Handle legacy SSE transport POST messages
                                Microsoft.PowerShell.Utility\Write-Host "Legacy SSE Message: $($jsonRequest.method)" -ForegroundColor Yellow
                                $responseJson = HandleGenXdevMCPServerMCPRequest -Request $jsonRequest -Functions $functions -ExposedCmdLets $ExposedCmdLets -NoConfirmationToolFunctionNames $NoConfirmationToolFunctionNames -MaxOutputLength $MaxOutputLength
                            }
                            default {
                                $statusCode = 404
                                $responseJson = @{
                                    error = @{
                                        code    = -32601
                                        message = 'Method not found'
                                    }
                                } | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 50
                            }
                        }

                        # Send response
                        $response.StatusCode = $statusCode
                        $response.ContentType = 'application/json'
                        $responseBytes = [System.Text.Encoding]::UTF8.GetBytes($responseJson)
                        $response.ContentLength64 = $responseBytes.Length
                        $response.OutputStream.Write($responseBytes, 0, $responseBytes.Length)
                        $response.Close()
                    }
                    catch {
                        # Handle request-specific exceptions without stopping the server
                        Microsoft.PowerShell.Utility\Write-Verbose "Request handling error: $($_.Exception.Message)"
                        try {
                            if (-not $response.HeadersSent) {
                                $response.StatusCode = 500
                                $response.ContentType = 'application/json'
                                $errorJson = @{
                                    error = @{
                                        code    = -32603
                                        message = 'Internal server error'
                                    }
                                } | Microsoft.PowerShell.Utility\ConvertTo-Json -Depth 10
                                $errorBytes = [System.Text.Encoding]::UTF8.GetBytes($errorJson)
                                $response.ContentLength64 = $errorBytes.Length
                                $response.OutputStream.Write($errorBytes, 0, $errorBytes.Length)
                            }
                            $response.Close()
                        }
                        catch {
                            # Ignore errors when trying to send error response
                        }
                    }

                    # Yield the thread briefly so a tight accept loop can never
                    # spin a whole core.
                    Microsoft.PowerShell.Utility\Start-Sleep -Milliseconds 1
                }
            }
            catch [System.Management.Automation.PipelineStoppedException] {
                # Ctrl+C pressed — clean shutdown, no restart
                if ($listener.IsListening) {
                    $listener.Stop()
                }
                $listener.Close()
                Microsoft.PowerShell.Utility\Write-Host 'Server stopped.' -ForegroundColor Yellow
                return
            }
            catch [System.Net.HttpListenerException] {
                if ($_.Exception.ErrorCode -eq 995) {
                    # WSA_OPERATION_ABORTED – listener was stopped
                    Microsoft.PowerShell.Utility\Write-Verbose 'Listener stopped, restarting...'
                }
                else {
                    Microsoft.PowerShell.Utility\Write-Warning "Server listener error (restarting): $($_.Exception.Message)"
                }
                try { $listener.Stop() } catch { }
                Microsoft.PowerShell.Utility\Start-Sleep 1
            }
            catch {
                Microsoft.PowerShell.Utility\Write-Warning "Unexpected server error (restarting): $($_.Exception.Message)"
                try { $listener.Stop() } catch { }
                Microsoft.PowerShell.Utility\Start-Sleep 1
            }
        }
    }
}