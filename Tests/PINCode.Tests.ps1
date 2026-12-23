BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')
}

Describe 'Request-ABRPINCodeForElevation' {
  It 'sends <Path> for <Case>' -ForEach @(
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/inventory/123/pin' }
    @{ Case = '-ComputerName'; Params = @{ ComputerName = 'PC1' }; Path = '/inventory/PC1/pin' }
    @{ Case = 'special characters in -ComputerName'; Params = @{ ComputerName = 'a/b?c#d' }; Path = '/inventory/a%2Fb%3Fc%23d/pin' }
  ) {
    $Result = Request-ABRPINCodeForElevation @Params -Pin1 '012345'

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Get'
    $Result.Uri | Should -Be "https://api.test$Path"
    ConvertTo-HeaderText $Result.Headers | Should -Be 'pin1=012345;pintype=Challenge'
  }

  It 'rejects the PIN <Pin>' -ForEach @(
    @{ Pin = '12345' }
    @{ Pin = '1234567' }
    @{ Pin = '12a456' }
  ) {
    { Request-ABRPINCodeForElevation -Id 123 -Pin1 $Pin } | Should -Throw
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly
  }

  It 'accepts the Id from the pipeline' {
    $Result = [PSCustomObject]@{ id = 123 } | Request-ABRPINCodeForElevation -Pin1 '012345'

    $Result.Uri | Should -Be 'https://api.test/inventory/123/pin'
  }
}

Describe 'Request-ABRPINCodeForUninstall' {
  It 'sends <Path> for <Case>' -ForEach @(
    @{ Case = '-Id'; Params = @{ Id = 123 }; Path = '/inventory/123/pin' }
    @{ Case = '-ComputerName'; Params = @{ ComputerName = 'PC1' }; Path = '/inventory/PC1/pin' }
    @{ Case = 'special characters in -ComputerName'; Params = @{ ComputerName = 'a/b?c#d' }; Path = '/inventory/a%2Fb%3Fc%23d/pin' }
  ) {
    $Result = Request-ABRPINCodeForUninstall @Params

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Get'
    $Result.Uri | Should -Be "https://api.test$Path"
    ConvertTo-HeaderText $Result.Headers | Should -Be 'pintype=UninstallPIN'
  }

  It 'accepts the Id from the pipeline' {
    $Result = [PSCustomObject]@{ id = 123 } | Request-ABRPINCodeForUninstall

    $Result.Uri | Should -Be 'https://api.test/inventory/123/pin'
  }
}
