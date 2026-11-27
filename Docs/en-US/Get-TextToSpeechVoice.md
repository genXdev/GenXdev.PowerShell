# Get-TextToSpeechVoice

> **SubModule:** GenXdev.Console | **Type:** Function | **Aliases:** `findvoice`

## Synopsis

> Lists and searches Fish Audio voices for text-to-speech.

## Description

Queries the Fish Audio voice library and returns voice models that can be
used with Start-TextToSpeech -VoiceId. Results can be filtered by title,
language, tag and ownership. Results are always sorted by relevance, with
the best matches first.
Languages are validated against the GenXdev BCP 47 dictionary, so both
language names ('English', 'Dutch') and codes ('en', 'nl') are accepted.
The default is English; use -AnyLanguage to search all languages.
When no API key is configured, the cmdlet explains how to create and store
one at https://fish.audio/app/api-keys.


## Syntax


```powershell
Get-TextToSpeechVoice [[-Title] <String>] [-AnyLanguage] [-ApiKey <String>] [-Id <String>] [-Language <String[]>] [-Mine] [-PageNumber <Int32>] [-PageSize <Int32>] [-SessionOnly] [-Tag <String[]>] [<CommonParameters>]
```

## Parameters

| Name | Type | Required | Description |
|:---|:---|:---:|:---|
| `-Title` | String | ☐ | Filter by title text |
| `-Id` | String | ☐ | Voice model id |
| `-Language` | String[] | ☐ | Filter by language name or code, e.g. English<br>or en |
| `-AnyLanguage` | SwitchParameter | ☐ | Do not filter by language |
| `-Tag` | String[] | ☐ | Filter by tag, e.g. narration |
| `-Mine` | SwitchParameter | ☐ | Only return voices owned by your account |
| `-PageSize` | Int32 | ☐ | Number of results per page, 1 to 100 |
| `-PageNumber` | Int32 | ☐ | Page number, starting at 1 |
| `-ApiKey` | String | ☐ | Fish Audio API key |
| `-SessionOnly` | SwitchParameter | ☐ | Use alternative settings stored in session<br>for  preferences |

## Examples



```powershell
Get-TextToSpeechVoice "Bart Simpson"
Searches English voice titles for 'Bart Simpson'.
```



```powershell
Get-TextToSpeechVoice -Language Dutch
Lists Dutch voices.
```



```powershell
Get-TextToSpeechVoice -AnyLanguage -Title 'Friendly' |
Set-TextToSpeechVoice -Preview
Searches all languages and previews the first selected voice.
```



```powershell
Get-TextToSpeechVoice -Id 'abc123'
Returns one voice model by id.
```

## Parameter Details

### `-Title <String>`

> Filter by title text

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | 0 |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Id <String>`

> Voice model id

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | True (ByPropertyName) |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Language <String[]>`

> Filter by language name or code, e.g. English  or en

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | `@('en')` |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-AnyLanguage`

> Do not filter by language

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Tag <String[]>`

> Filter by tag, e.g. narration

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-Mine`

> Only return voices owned by your account

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-PageSize <Int32>`

> Number of results per page, 1 to 100

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | `20` |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

### `-PageNumber <Int32>`

> Page number, starting at 1

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | Named |
| **Default value** | `1` |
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

- `GenXdev.Helpers.TextToSpeechVoiceInfo`

## Related Links

- [Clear-TextToSpeechCache](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Clear-TextToSpeechCache.md)
- [Export-TextToSpeech](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Export-TextToSpeech.md)
- [Get-IsSpeaking](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Get-IsSpeaking.md)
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
