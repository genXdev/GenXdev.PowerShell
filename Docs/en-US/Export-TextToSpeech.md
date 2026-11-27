# Export-TextToSpeech

> **SubModule:** GenXdev.Console | **Type:** Function | **Aliases:** —

## Synopsis

> Exports text as a spoken audio file using Fish Audio.

## Description

Synthesizes text with the Fish Audio API and writes it to a .wav or .mp3
file without playing it. The output format is taken from the file extension.
The same API key, voice and cache settings as Start-TextToSpeech are used.
Create an API key at https://fish.audio/app/api-keys and store it with
Set-TextToSpeechApiKey. Use Get-TextToSpeechVoice to find a voice model id.


## Syntax


```powershell
Export-TextToSpeech -Lines <String[]> -Path <String> [-ApiKey <String>] [-Force] [-Model <String>] [-NoCache] [-PassThru] [-Rate <String>] [-SessionOnly] [-VoiceId <String>] [-Volume <String>] [<CommonParameters>]
```

## Parameters

| Name | Type | Required | Description |
|:---|:---|:---:|:---|
| `-Lines` | String[] | ✅ | Text to synthesize |
| `-Path` | String | ✅ | Output file path (.mp3 or .wav) |
| `-VoiceId` | String | ☐ | Fish Audio voice model id |
| `-Model` | String | ☐ | Fish Audio TTS model, e.g. s2.1-pro-free |
| `-Rate` | String | ☐ | Speech rate, e.g. "+0%", "-20%", "+50% |
| `-Volume` | String | ☐ | Volume level, e.g. "+0%", "-25%", "+100% |
| `-ApiKey` | String | ☐ | Fish Audio API key |
| `-Force` | SwitchParameter | ☐ | Overwrite the output file when it exists |
| `-NoCache` | SwitchParameter | ☐ | Bypass the synthesized-audio cache |
| `-PassThru` | SwitchParameter | ☐ | Return the written file |
| `-SessionOnly` | SwitchParameter | ☐ | Use alternative settings stored in session<br>for  preferences |

## Examples



```powershell
Export-TextToSpeech 'Hello world' .\hello.mp3
Writes an MP3 file with the default voice.
```



```powershell
'Line one', 'Line two' | Export-TextToSpeech -Path .\speech.wav -VoiceId 'abc123'
Writes both lines to one WAV file using the given voice.
```



```powershell
Export-TextToSpeech 'Welcome' .\welcome.mp3 -Force -PassThru
Overwrites an existing file and returns it.
```

## Parameter Details

### `-Lines <String[]>`

> Text to synthesize

| Property | Value |
|:---|:---|
| **Required?** | Yes |
| **Position?** | 0 |
| **Default value** | *(none)* |
| **Accept pipeline input?** | True (ByValue) |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Path <String>`

> Output file path (.mp3 or .wav)

| Property | Value |
|:---|:---|
| **Required?** | Yes |
| **Position?** | 1 |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-VoiceId <String>`

> Fish Audio voice model id

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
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
| **Default value** | *(none)* |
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
| **Default value** | *(none)* |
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

### `-Force`

> Overwrite the output file when it exists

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

> Return the written file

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

## Outputs

- `IO.FileInfo`

## Related Links

- [Clear-TextToSpeechCache](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Clear-TextToSpeechCache.md)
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
- [Start-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Start-TextToSpeech.md)
- [Stop-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Stop-TextToSpeech.md)
- [Suspend-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Suspend-TextToSpeech.md)
- [UtcNow](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/UtcNow.md)
