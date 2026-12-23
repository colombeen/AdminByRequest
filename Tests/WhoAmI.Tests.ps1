BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')
}

Describe 'Get-ABRWhoAmI' {
  It 'sends GET /whoami without filters' {
    $Result = Get-ABRWhoAmI

    @($Result).Count | Should -Be 1
    $Result.Method | Should -Be 'Get'
    $Result.Uri | Should -Be 'https://api.test/whoami'
    ConvertTo-HeaderText $Result.Headers | Should -Be ''
  }
}
