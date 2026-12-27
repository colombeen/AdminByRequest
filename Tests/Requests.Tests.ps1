BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')
}

Describe 'Get-ABRRequest' {
  It 'sends <Path> [<Headers>] for <Case>' -ForEach @(
    @{ Case = 'no parameters'; Params = @{}; Path = '/requests'; Headers = '' }
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/requests/123'; Headers = '' }
    @{ Case = '-Status and -Last'; Params = @{ Status = 'Denied'; Last = 10000 }; Path = '/requests'; Headers = 'last=10000;status=denied' }
    @{ Case = '-StartId and -Take'; Params = @{ StartId = 5; Take = 10000 }; Path = '/requests'; Headers = 'startid=5;take=10000' }
    @{ Case = 'the alias -Limit'; Params = @{ Limit = 7 }; Path = '/requests'; Headers = 'take=7' }
    @{ Case = '-WantScanDetails'; Params = @{ Id = 123; WantScanDetails = $true }; Path = '/requests/123'; Headers = 'wantscandetails=1' }
  ) {
    $Result = Get-ABRRequest @Params

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Get'
    $Result.Uri | Should -Be "https://api.test$Path"
    ConvertTo-HeaderText $Result.Headers | Should -Be $Headers
  }

  It 'rejects <Case>' -ForEach @(
    @{ Case = '-Take 10001'; Params = @{ Take = 10001 } }
    @{ Case = '-Last 0'; Params = @{ Last = 0 } }
    @{ Case = 'an unknown status'; Params = @{ Status = 'Other' } }
  ) {
    { Get-ABRRequest @Params } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }
}

Describe 'Approve-ABRRequest' {
  BeforeEach {
    Reset-ABRTestState
  }

  It 'sends PUT with only the Id by default' {
    $Result = Approve-ABRRequest -Id 123

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Put'
    $Result.Uri | Should -Be 'https://api.test/requests/123'
    ConvertTo-HeaderText $Result.Headers | Should -Be ''
  }

  It 'sends the approver' {
    $Result = Approve-ABRRequest -Id 123 -ApprovedBy 'john.doe@company.tld'

    ConvertTo-HeaderText $Result.Headers | Should -Be 'approvedby=john.doe@company.tld'
  }

  It 'uses the UserMail from the connection as the approver' {
    Set-ABRConnection -APIKey 'key-1' -Region 'EU-NL' -UserMail 'saved@company.tld'

    ConvertTo-HeaderText (Approve-ABRRequest -Id 123).Headers | Should -Be 'approvedby=saved@company.tld'
  }

  It 'accepts Ids from the pipeline' {
    $Result = [PSCustomObject]@{ id = 1 }, [PSCustomObject]@{ id = 2 } | Approve-ABRRequest

    $Result.Uri | Should -Be @('https://api.test/requests/1', 'https://api.test/requests/2')
  }

  It 'sends nothing for Id <_>' -ForEach 0, -1 {
    { Approve-ABRRequest -Id $_ } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }
}

Describe 'Deny-ABRRequest' {
  BeforeEach {
    Reset-ABRTestState
  }

  It 'sends DELETE with only the Id by default' {
    $Result = Deny-ABRRequest -Id 123

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Delete'
    $Result.Uri | Should -Be 'https://api.test/requests/123'
    ConvertTo-HeaderText $Result.Headers | Should -Be ''
  }

  It 'sends the reason and the denier' {
    $Result = Deny-ABRRequest -Id 123 -Reason 'Not allowed' -DeniedBy 'john.doe@company.tld'

    ConvertTo-HeaderText $Result.Headers | Should -Be 'deniedby=john.doe@company.tld;reason=Not allowed'
  }

  It 'uses the UserMail from the connection as the denier' {
    Set-ABRConnection -APIKey 'key-1' -Region 'EU-NL' -UserMail 'saved@company.tld'

    ConvertTo-HeaderText (Deny-ABRRequest -Id 123).Headers | Should -Be 'deniedby=saved@company.tld'
  }

  It 'accepts Ids from the pipeline' {
    $Result = [PSCustomObject]@{ id = 1 }, [PSCustomObject]@{ id = 2 } | Deny-ABRRequest

    $Result.Uri | Should -Be @('https://api.test/requests/1', 'https://api.test/requests/2')
  }

  It 'sends nothing for Id <_>' -ForEach 0, -1 {
    { Deny-ABRRequest -Id $_ } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }
}
