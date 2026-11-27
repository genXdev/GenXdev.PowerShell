# Set-TextToSpeechVoice

> **SubModule:** GenXdev.Console | **Type:** Function | **Aliases:** `setvoice`

## Synopsis

> Stores the default Fish Audio voice used by Start-TextToSpeech.

## Description

Persists a Fish Audio voice model id as the default voice for
Start-TextToSpeech. Use Get-TextToSpeechVoice to find a voice id. The
selected voice can be previewed immediately with -Preview, and the stored
default can be removed with -Clear.


## Syntax


```powershell
Set-TextToSpeechVoice -Id <String> [-Preview] [-PreviewText <String>] [<CommonParameters>]

Set-TextToSpeechVoice -Clear [<CommonParameters>]

Set-TextToSpeechVoice [-SessionOnly] [<CommonParameters>]
```

## Parameters

| Name | Type | Required | Description |
|:---|:---|:---:|:---|
| `-Id` | String | ✅ | Fish Audio voice model id |
| `-Preview` | SwitchParameter | ☐ | Speak a sample with the selected voice |
| `-PreviewText` | String | ☐ | Text to speak when previewing |
| `-Clear` | SwitchParameter | ✅ | Remove the stored default voice |
| `-SessionOnly` | SwitchParameter | ☐ | Use alternative settings stored in session<br>for  preferences |

## Examples



```powershell
Get-TextToSpeechVoice -Language nl | Set-TextToSpeechVoice -Preview
Stores the first Dutch voice as the default and previews it.
```



```powershell
Set-TextToSpeechVoice -Id 'abc123' -Preview -PreviewText 'Hello there'
Stores a voice and previews it with custom text.
```



```powershell
Set-TextToSpeechVoice -Clear
Removes the stored default voice.
```

## Parameter Details

### `-Id <String>`

> Fish Audio voice model id

| Property | Value |
|:---|:---|
| **Required?** | Yes |
| **Position?** | 0 |
| **Default value** | *(none)* |
| **Accept pipeline input?** | True (ByPropertyName) |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |
| **Parameter set** | set |

<hr/>

### `-Preview`

> Speak a sample with the selected voice

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |
| **Parameter set** | set |

<hr/>

### `-PreviewText <String>`

> Text to speak when previewing

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | `'Hello, this is the selected voice.'` |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |
| **Parameter set** | set |

<hr/>

### `-Clear`

> Remove the stored default voice

| Property | Value |
|:---|:---|
| **Required?** | Yes |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |
| **Parameter set** | clear |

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
- [sidebyside](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/sidebyside.md)
- [Start-SnakeGame](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Start-SnakeGame.md)
- [Start-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Start-TextToSpeech.md)
- [Stop-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Stop-TextToSpeech.md)
- [Suspend-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Suspend-TextToSpeech.md)
- [UtcNow](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/UtcNow.md)
