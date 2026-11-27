# Set-TextToSpeechApiKey

> **SubModule:** GenXdev.Console | **Type:** Function | **Aliases:** —

## Synopsis

> Stores the Fish Audio API key used for text-to-speech.

## Description

Stores the Fish Audio API key in the GenXdev preferences store or, with
-SessionOnly, in the current session. The key is validated with one API
call before it is stored unless -SkipValidation is specified.
Create an API key at https://fish.audio/app/api-keys. A free tier is
available. The key can also be supplied through the FISH_API_KEY or
FISH_AUDIO_API_KEY environment variables.


## Syntax


```powershell
Set-TextToSpeechApiKey -ApiKey <String> [-SessionOnly] [-SkipValidation] [<CommonParameters>]
```

## Parameters

| Name | Type | Required | Description |
|:---|:---|:---:|:---|
| `-ApiKey` | String | ✅ | Fish Audio API key from <br>https://fish.audio/app/api-keys |
| `-SessionOnly` | SwitchParameter | ☐ | Store the key only in the current session |
| `-SkipValidation` | SwitchParameter | ☐ | Skip the API validation call |

## Examples



```powershell
Set-TextToSpeechApiKey -ApiKey 'your-key'
Validates and stores the API key persistently.
```



```powershell
Set-TextToSpeechApiKey -ApiKey 'your-key' -SessionOnly
Stores the API key for the current session only.
```

## Parameter Details

### `-ApiKey <String>`

> Fish Audio API key from  https://fish.audio/app/api-keys

| Property | Value |
|:---|:---|
| **Required?** | Yes |
| **Position?** | 0 |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-SessionOnly`

> Store the key only in the current session

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-SkipValidation`

> Skip the API validation call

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
- [Set-TextToSpeechVoice](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Set-TextToSpeechVoice.md)
- [sidebyside](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/sidebyside.md)
- [Start-SnakeGame](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Start-SnakeGame.md)
- [Start-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Start-TextToSpeech.md)
- [Stop-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Stop-TextToSpeech.md)
- [Suspend-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Suspend-TextToSpeech.md)
- [UtcNow](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/UtcNow.md)
