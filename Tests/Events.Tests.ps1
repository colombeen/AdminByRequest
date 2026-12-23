BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')
}

Describe 'Get-ABREvent' {
  It 'sends <Path> [<Headers>] for <Case>' -ForEach @(
    @{ Case = 'no parameters'; Params = @{}; Path = '/events'; Headers = '' }
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/events/123'; Headers = '' }
    @{ Case = '-ComputerName'; Params = @{ ComputerName = 'PC1'; Last = 10 }; Path = '/computers/PC1/events'; Headers = 'last=10' }
    @{ Case = '-UserName'; Params = @{ UserName = 'Doe John' }; Path = '/users/Doe%20John/events'; Headers = '' }
    @{ Case = 'special characters in -ComputerName'; Params = @{ ComputerName = 'a/b?c#d' }; Path = '/computers/a%2Fb%3Fc%23d/events'; Headers = '' }
    @{ Case = 'a domain in -UserName'; Params = @{ UserName = 'DOMAIN\jdoe' }; Path = '/users/DOMAIN%5Cjdoe/events'; Headers = '' }
    @{ Case = '-StartId and -Take'; Params = @{ StartId = 5; Take = 10000 }; Path = '/events'; Headers = 'startid=5;take=10000' }
    @{ Case = 'the alias -Limit'; Params = @{ Limit = 7 }; Path = '/events'; Headers = 'take=7' }
    @{ Case = 'a code above 150'; Params = @{ Code = 223 }; Path = '/events'; Headers = 'code=223' }
    @{ Case = 'the alias -EventCode'; Params = @{ EventCode = 5 }; Path = '/events'; Headers = 'code=5' }
    @{ Case = '-Days 0'; Params = @{ Days = 0 }; Path = '/events'; Headers = 'days=0' }
    @{ Case = 'dates'; Params = @{ StartDate = '2023-01-02'; EndDate = '2023-11-30' }; Path = '/events'; Headers = 'enddate=2023-11-30;startdate=2023-01-02' }
  ) {
    $Result = Get-ABREvent @Params

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Get'
    $Result.Uri | Should -Be "https://api.test$Path"
    ConvertTo-HeaderText $Result.Headers | Should -Be $Headers
  }

  It 'rejects <Case>' -ForEach @(
    @{ Case = '-Take 10001'; Params = @{ Take = 10001 } }
    @{ Case = '-Last 0'; Params = @{ Last = 0 } }
    @{ Case = '-Code 0'; Params = @{ Code = 0 } }
    @{ Case = '-Days -1'; Params = @{ Days = -1 } }
    @{ Case = '-Id together with -Take'; Params = @{ Id = 1; Take = 5 } }
  ) {
    { Get-ABREvent @Params } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }
}

Describe 'Get-ABREventCode' {
  It 'returns every code once, with a text' {
    $Codes = Get-ABREventCode

    $Codes.Count | Should -BeGreaterThan 80
    @($Codes.EventCode | Select-Object -Unique).Count | Should -Be $Codes.Count
    $Codes | Where-Object { $_.EventCode -notmatch '^\d+$' -or -not $_.EventText } | Should -BeNullOrEmpty
  }

  It 'returns the text for code <Code>' -ForEach @(
    @{ Code = 1; Text = 'User added to local admins group' }
    @{ Code = 220; Text = 'Remote kill issued' }
    @{ Code = 222; Text = 'Admin Session attempted in blackout period' }
    @{ Code = 223; Text = 'Remote kill executed' }
  ) {
    (Get-ABREventCode -EventCode $Code).EventText | Should -Be $Text
  }

  It 'accepts several codes' {
    (Get-ABREventCode -EventCode 5, 6).EventCode | Should -Be @('5', '6')
  }

  It 'filters on text with wildcards' {
    (Get-ABREventCode -EventText '*Remote kill*').EventCode | Should -Be @('220', '223')
  }

  It 'returns nothing for an unknown code' {
    Get-ABREventCode -EventCode 999 | Should -BeNullOrEmpty
  }

  It 'only lists codes that Get-ABREvent accepts' {
    { Get-ABREventCode | ForEach-Object { Get-ABREvent -Code $_.EventCode } } | Should -Not -Throw
  }

  It 'does not call the API' {
    Get-ABREventCode | Out-Null

    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }
}
