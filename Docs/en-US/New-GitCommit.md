# New-GitCommit

> **SubModule:** GenXdev.Coding.Git | **Type:** Cmdlet | **Aliases:** `commit`

## Synopsis

> Creates a new git commit with all changes and pushes when an upstream is configured.

## Description

Stages all changes in the current git repository, creates a commit with the specified title, and pushes the changes when the current branch has an upstream configured. Local-only repositories without an upstream are committed without pushing.


## Syntax


```powershell
New-GitCommit [[-Title] <String>] [<CommonParameters>]
```

## Parameters

| Name | Type | Required | Description |
|:---|:---|:---:|:---|
| `-Title` | String | ☐ | The commit message title to use |

## Examples


```powershell
New-GitCommit -Title "Added new authentication feature"
```

Create a commit with a custom message "Added new authentication feature".


```powershell
commit "Hotfix for login issue"
```

Create a commit using the 'commit' alias with default message.

## Parameter Details

### `-Title <String>`

> The commit message title to use

| Property | Value |
|:---|:---|
| **Required?** | No |
| **Position?** | 0 |
| **Default value** | *(none)* |
| **Accept pipeline input?** | False |
| **Aliases** | *(none)* |
| **Accept wildcard characters?** | No |

<hr/>

## Related Links

- [Get-GitChangedFiles](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/Get-GitChangedFiles.md)
- [PermanentlyDeleteGitFolders](https://github.com/genXdev/GenXdev.PowerShell/blob/main/Docs/en-US/PermanentlyDeleteGitFolders.md)
