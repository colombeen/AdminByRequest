BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')
}

Describe 'Get-ABRAuditlog' {
  It 'sends <Path> [<Headers>] for <Case>' -ForEach @(
    @{ Case = 'no parameters'; Params = @{}; Path = '/auditlog'; Headers = '' }
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/auditlog/123'; Headers = '' }
    @{ Case = '-Id with scan details'; Params = @{ Id = 123; WantScanDetails = $true }; Path = '/auditlog/123'; Headers = 'wantscandetails=1' }
    @{ Case = '-ComputerName'; Params = @{ ComputerName = 'PC1'; Last = 10 }; Path = '/computers/PC1/auditlog'; Headers = 'last=10' }
    @{ Case = '-UserName'; Params = @{ UserName = 'Doe John' }; Path = '/users/Doe%20John/auditlog'; Headers = '' }
    @{ Case = 'special characters in -ComputerName'; Params = @{ ComputerName = 'a/b?c#d' }; Path = '/computers/a%2Fb%3Fc%23d/auditlog'; Headers = '' }
    @{ Case = 'a domain in -UserName'; Params = @{ UserName = 'DOMAIN\jdoe' }; Path = '/users/DOMAIN%5Cjdoe/auditlog'; Headers = '' }
    @{ Case = '-StartId and -Take'; Params = @{ StartId = 5; Take = 10000 }; Path = '/auditlog'; Headers = 'startid=5;take=10000' }
    @{ Case = 'the alias -Limit'; Params = @{ Limit = 7 }; Path = '/auditlog'; Headers = 'take=7' }
    @{ Case = '-Type and -Status'; Params = @{ Type = 'Session'; Status = 'Approved' }; Path = '/auditlog'; Headers = 'status=approved;type=session' }
    @{ Case = '-Days 0'; Params = @{ Days = 0 }; Path = '/auditlog'; Headers = 'days=0' }
    @{ Case = 'dates'; Params = @{ StartDate = '2023-01-02'; EndDate = '2023-11-30' }; Path = '/auditlog'; Headers = 'enddate=2023-11-30;startdate=2023-01-02' }
    @{ Case = '-Delta'; Params = @{ Delta = $true }; Path = '/auditlog/delta'; Headers = '' }
    @{ Case = '-Delta with -DeltaTime'; Params = @{ Delta = $true; DeltaTime = '637795099840708375' }; Path = '/auditlog/delta'; Headers = 'deltaTime=637795099840708375' }
    @{ Case = '-Delta with filters'; Params = @{ Delta = $true; Type = 'App'; Status = 'Denied'; Days = 3; StartId = 9 }; Path = '/auditlog/delta'; Headers = 'days=3;startid=9;status=denied;type=app' }
  ) {
    $Result = Get-ABRAuditlog @Params

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Get'
    $Result.Uri | Should -Be "https://api.test$Path"
    ConvertTo-HeaderText $Result.Headers | Should -Be $Headers
  }

  It 'rejects <Case>' -ForEach @(
    @{ Case = '-Take 0'; Params = @{ Take = 0 } }
    @{ Case = '-Take 10001'; Params = @{ Take = 10001 } }
    @{ Case = '-Last 10001'; Params = @{ Last = 10001 } }
    @{ Case = '-Days -1'; Params = @{ Days = -1 } }
    @{ Case = 'an unknown type'; Params = @{ Type = 'Other' } }
    @{ Case = 'an unknown status'; Params = @{ Status = 'Other' } }
    @{ Case = '-Take together with -Delta'; Params = @{ Delta = $true; Take = 5 } }
    @{ Case = '-DeltaTime without -Delta'; Params = @{ ComputerName = 'PC1'; DeltaTime = '1' } }
  ) {
    { Get-ABRAuditlog @Params } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }

  It 'accepts Ids from the pipeline' {
    $Result = [PSCustomObject]@{ Id = 1 }, [PSCustomObject]@{ Id = 2 } | Get-ABRAuditlog

    $Result.Uri | Should -Be @('https://api.test/auditlog/1', 'https://api.test/auditlog/2')
  }
}
