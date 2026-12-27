BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')
}

Describe 'Get-ABRInventory' {
  It 'sends <Path> [<Headers>] for <Case>' -ForEach @(
    @{ Case = 'no parameters'; Params = @{}; Path = '/inventory'; Headers = '' }
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/inventory/123'; Headers = '' }
    @{ Case = '-ComputerName'; Params = @{ ComputerName = 'PC1' }; Path = '/inventory/PC1'; Headers = '' }
    @{ Case = 'special characters in -ComputerName'; Params = @{ ComputerName = 'a/b?c#d' }; Path = '/inventory/a%2Fb%3Fc%23d'; Headers = '' }
    @{ Case = '-StartId and -Take'; Params = @{ StartId = 5; Take = 10 }; Path = '/inventory'; Headers = 'startid=5;take=10' }
    @{ Case = '-WantSoftware and -WantGroups'; Params = @{ Id = 123; WantSoftware = $true; WantGroups = $true }; Path = '/inventory/123'; Headers = 'wantgroups=1;wantsoftware=1' }
  ) {
    $Result = Get-ABRInventory @Params

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Get'
    $Result.Uri | Should -Be "https://api.test$Path"
    ConvertTo-HeaderText $Result.Headers | Should -Be $Headers
  }

  It 'rejects -Take 10001' {
    { Get-ABRInventory -Take 10001 } | Should -Throw
  }
}

Describe 'Remove-ABRInventory' {
  It 'sends DELETE <Path> for <Case>' -ForEach @(
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/inventory/123' }
    @{ Case = '-ComputerName'; Params = @{ ComputerName = 'PC1' }; Path = '/inventory/PC1' }
    @{ Case = 'special characters in -ComputerName'; Params = @{ ComputerName = 'a/b?c#d' }; Path = '/inventory/a%2Fb%3Fc%23d' }
  ) {
    $Result = Remove-ABRInventory @Params -Confirm:$false

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Delete'
    $Result.Uri | Should -Be "https://api.test$Path"
  }

  It 'sends nothing for <Case>' -ForEach @(
    @{ Case = '-Id 0'; Params = @{ Id = 0 } }
    @{ Case = 'a negative Id'; Params = @{ Id = -1 } }
    @{ Case = 'an empty computer name'; Params = @{ ComputerName = '' } }
    @{ Case = 'a computer name of only dots'; Params = @{ ComputerName = '..' } }
    @{ Case = 'a computer name of only spaces'; Params = @{ ComputerName = '  ' } }
  ) {
    { Remove-ABRInventory @Params -Confirm:$false } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }

  It 'needs a target in every parameter set' {
    # Calling the function without a target would prompt for it, so check the definition instead
    $Command = Get-Command -Name 'Remove-ABRInventory'

    $Command.Parameters['Id'].ParameterSets['Id'].IsMandatory | Should -BeTrue
    $Command.Parameters['ComputerName'].ParameterSets['Computer'].IsMandatory | Should -BeTrue
  }

  It 'sends nothing with -WhatIf' {
    Remove-ABRInventory -Id 123 -WhatIf

    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }
}

Describe 'Set-ABRInventoryOwner' {
  BeforeAll {
    $Owner = @{ Sid = 'S-1-5-21-1-2-3-1001'; AccountName = 'jdoe'; FullName = ('Jos{0} Doe' -f [char]0xE9) }
  }

  It 'sends POST <Path> for <Case>' -ForEach @(
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/inventory/123/owner' }
    @{ Case = '-ComputerName'; Params = @{ ComputerName = 'PC1' }; Path = '/inventory/PC1/owner' }
    @{ Case = 'special characters in -ComputerName'; Params = @{ ComputerName = 'a/b?c#d' }; Path = '/inventory/a%2Fb%3Fc%23d/owner' }
  ) {
    $Result = Set-ABRInventoryOwner @Params @Owner -Confirm:$false

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Post'
    $Result.Uri | Should -Be "https://api.test$Path"
  }

  It 'sends the owner as JSON in UTF-8' {
    $Result = Set-ABRInventoryOwner -Id 123 @Owner -Confirm:$false
    $Body = [System.Text.Encoding]::UTF8.GetString($Result.Body) | ConvertFrom-Json

    $Result.ContentType | Should -Be 'application/json'
    $Body.sid | Should -Be $Owner.Sid
    $Body.accountName | Should -Be $Owner.AccountName
    $Body.fullName | Should -Be $Owner.FullName
  }

  It 'accepts the Id from the pipeline' {
    $Result = [PSCustomObject]@{ id = 123 } | Set-ABRInventoryOwner @Owner -Confirm:$false

    $Result.Uri | Should -Be 'https://api.test/inventory/123/owner'
  }

  It 'sends nothing for -Id 0' {
    { Set-ABRInventoryOwner -Id 0 @Owner -Confirm:$false } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }

  It 'sends nothing with -WhatIf' {
    Set-ABRInventoryOwner -Id 123 @Owner -WhatIf

    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }
}

Describe 'Clear-ABRInventoryOwner' {
  It 'sends DELETE <Path> for <Case>' -ForEach @(
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/inventory/123/owner' }
    @{ Case = '-ComputerName'; Params = @{ ComputerName = 'PC1' }; Path = '/inventory/PC1/owner' }
    @{ Case = 'special characters in -ComputerName'; Params = @{ ComputerName = 'a/b?c#d' }; Path = '/inventory/a%2Fb%3Fc%23d/owner' }
  ) {
    $Result = Clear-ABRInventoryOwner @Params -Confirm:$false

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Delete'
    $Result.Uri | Should -Be "https://api.test$Path"
  }

  It 'accepts the Id from the pipeline' {
    $Result = [PSCustomObject]@{ id = 123 } | Clear-ABRInventoryOwner -Confirm:$false

    $Result.Uri | Should -Be 'https://api.test/inventory/123/owner'
  }

  It 'sends nothing for -Id 0' {
    { Clear-ABRInventoryOwner -Id 0 -Confirm:$false } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }

  It 'sends nothing with -WhatIf' {
    Clear-ABRInventoryOwner -Id 123 -WhatIf

    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }
}
