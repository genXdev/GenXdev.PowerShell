# Start-TextToSpeech

> **SubModule:** GenXdev.Console | **Type:** Function | **Aliases:** `say`

## Synopsis

> Converts text to speech using the Fish Audio text-to-speech API.

## Description

Uses the Fish Audio neural text-to-speech API to convert text to speech with
natural-sounding voices. Requires a Fish Audio API key. Create one at
https://fish.audio/app/api-keys and store it with Set-TextToSpeechApiKey, or
set the FISH_API_KEY environment variable.
Use Get-TextToSpeechVoice to find a voice model id, and
Set-TextToSpeechVoice to store a default voice. When no voice is specified
or stored, the Fish Audio default voice is used.
Synthesized audio is cached under
%LOCALAPPDATA%\GenXdev.PowerShell\TextToSpeechCache for fast repeated
playback. Use -NoCache to bypass the cache. Clear it with
Clear-TextToSpeechCache.


## Syntax


```powershell
Start-TextToSpeech -Lines <String[]> [<CommonParameters>]

Start-TextToSpeech [[-VoiceId] <String>] [-ApiKey <String>] [-AudioDevice <String>] [-Force] [-Model <String>] [-NoCache] [-PassThru] [-Rate <String>] [-SessionOnly] [-Volume <String>] [-Wait] [<CommonParameters>]
```

## Parameters

| Name | Type | Required | Description |
|:---|:---|:---:|:---|
| `-Lines` | String[] | ✅ | Text to be spoken |
| `-VoiceId` | String | ☐ | Fish Audio voice model id |
| `-Model` | String | ☐ | Fish Audio TTS model, e.g. s2.1-pro-free |
| `-Rate` | String | ☐ | Speech rate, e.g. "+0%", "-20%", "+50% |
| `-Volume` | String | ☐ | Volume level, e.g. "+0%", "-25%", "+100% |
| `-AudioDevice` | String | ☐ | Audio output device name or wildcard pattern |
| `-ApiKey` | String | ☐ | Fish Audio API key |
| `-NoCache` | SwitchParameter | ☐ | Bypass the synthesized-audio cache |
| `-PassThru` | SwitchParameter | ☐ | Output the text being spoken to the pipeline |
| `-Wait` | SwitchParameter | ☐ | Wait for speech to complete before continuing |
| `-Force` | SwitchParameter | ☐ | Interrupt current speech, speak now<br>(blocking),  then resume interrupted speech |
| `-SessionOnly` | SwitchParameter | ☐ | Use alternative settings stored in session<br>for  preferences |

## Examples



```powershell
Start-TextToSpeech -Lines "Hello World" -VoiceId "en-us-voice-id" -Wait
```



```powershell
"Hello World" | say
```



```powershell
say "Hello World" -Rate "+50%" -Volume "-10%"
```



```powershell
say "Alert!" -Force
<# Interrupts any ongoing speech to immediately speak "Alert!",
   then continues with the interrupted speech afterwards.
```

## Parameter Details

### `-Lines <String[]>`

> Text to be spoken

| Property | Value |
|:---|:---|
| **Required?** | Yes |
| **Position?** | 0 |
| **Default value** | *(none)* |
| **Accept pipeline input?** | True (ByValue) |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |
| **Parameter set** | strings |

<hr/>

### `-VoiceId <String>`

> Fish Audio voice model id

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | 1 |
| **Default value** | `$null` |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Model <String>`

> Fish Audio TTS model, e.g. s2.1-pro-free

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | `$null` |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Rate <String>`

> Speech rate, e.g. "+0%", "-20%", "+50%

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | `$null` |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Volume <String>`

> Volume level, e.g. "+0%", "-25%", "+100%

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | `$null` |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-AudioDevice <String>`

> Audio output device name or wildcard pattern

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-ApiKey <String>`

> Fish Audio API key

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-NoCache`

> Bypass the synthesized-audio cache

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-PassThru`

> Output the text being spoken to the pipeline

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | `pt` |
| **Accept wildcard characters?** | No |

<hr/>

### `-Wait`

> Wait for speech to complete before continuing

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Force`

> Interrupt current speech, speak now (blocking),  then resume interrupted speech

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-SessionOnly`

> Use alternative settings stored in session for  preferences

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

## Related Links

- [Clear-TextToSpeechCache](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Clear-TextToSpeechCache.md)
- [Export-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Export-TextToSpeech.md)
- [Get-IsSpeaking](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Get-IsSpeaking.md)
- [Get-TextToSpeechVoice](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Get-TextToSpeechVoice.md)
- [New-MicrosoftShellTab](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/New-MicrosoftShellTab.md)
- [Now](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Now.md)
- [Resume-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Resume-TextToSpeech.md)
- [SayDate](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/SayDate.md)
- [SayTime](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/SayTime.md)
- [secondscreen](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/secondscreen.md)
- [Set-TextToSpeechApiKey](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Set-TextToSpeechApiKey.md)
- [Set-TextToSpeechVoice](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Set-TextToSpeechVoice.md)
- [sidebyside](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/sidebyside.md)
- [Start-SnakeGame](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Start-SnakeGame.md)
- [Stop-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Stop-TextToSpeech.md)
- [Suspend-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Suspend-TextToSpeech.md)
- [UtcNow](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/UtcNow.md)
