BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')
}

Describe 'Invoke-ABRRequest' {
  BeforeEach {
    Reset-ABRTestState
  }

  It 'sends a GET request with the API key by default' {
    $Result = InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { Invoke-ABRRequest -URI '/whoami' }

    $Result.Method | Should -Be 'Get'
    $Result.Uri | Should -Be 'https://api.test/whoami'
    $Result.Headers['apikey'] | Should -Be 'test-api-key'
    $Result.TimeoutSec | Should -Be 0
    $Result.Body | Should -BeNullOrEmpty
    $Result.ContentType | Should -BeNullOrEmpty
  }

  It 'adds the API key to the given headers' {
    $Result = InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { Invoke-ABRRequest -URI '/requests' -Headers @{ status = 'denied' } }

    $Result.Headers['apikey'] | Should -Be 'test-api-key'
    $Result.Headers['status'] | Should -Be 'denied'
  }

  It 'keeps an API key that is already in the headers' {
    $Result = InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { Invoke-ABRRequest -URI '/requests' -Headers @{ apikey = 'other-key' } }

    $Result.Headers['apikey'] | Should -Be 'other-key'
  }

  It 'passes on the method, body, content type and timeout' {
    $Result = InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock {
      Invoke-ABRRequest -URI '/test' -Method 'Post' -Body '{"a":1}' -ContentType 'application/json' -Timeout 30
    }

    $Result.Method | Should -Be 'Post'
    $Result.Body | Should -Be '{"a":1}'
    $Result.ContentType | Should -Be 'application/json'
    $Result.TimeoutSec | Should -Be 30
  }

  It 'fails without sending a request when there is no connection information' {
    InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { $Script:ABR_API_URL = $null }

    { InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { Invoke-ABRRequest -URI '/whoami' } } | Should -Throw -ExpectedMessage 'Missing connection information*'
    Should -Invoke -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -Times 0 -Exactly -Scope It
  }

  It 'never shows the API key in the verbose output' {
    $Output = InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { Invoke-ABRRequest -URI '/requests' -Headers @{ status = 'denied' } -Verbose 4>&1 }
    $Verbose = @($Output | Where-Object { $_ -is [System.Management.Automation.VerboseRecord] } | ForEach-Object { $_.Message }) -join "`n"

    $Verbose | Should -Match 'status => denied'
    $Verbose | Should -Match 'apikey => \*+'
    $Verbose | Should -Not -Match 'test-api-key'
  }

  It 'passes on errors from the API' {
    Mock -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -MockWith { Throw '401 Unauthorized' }

    { InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { Invoke-ABRRequest -URI '/whoami' } } | Should -Throw -ExpectedMessage '*401 Unauthorized*'
  }
}

Describe 'Assert-ABRConfig' {
  BeforeEach {
    Reset-ABRTestState
    Mock -CommandName 'New-Item' -ModuleName 'AdminByRequest' -MockWith { }
  }

  It 'creates the folder and the file when they do not exist' {
    # Nothing exists until New-Item has been called for the file
    InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { $Script:ABR_Test_Created = $false }
    Mock -CommandName 'Test-Path' -ModuleName 'AdminByRequest' -MockWith { $Script:ABR_Test_Created }
    Mock -CommandName 'New-Item' -ModuleName 'AdminByRequest' -ParameterFilter { $ItemType -eq 'File' } -MockWith { $Script:ABR_Test_Created = $true }

    InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { Assert-ABRConfig }

    Should -Invoke -CommandName 'New-Item' -ModuleName 'AdminByRequest' -Times 1 -Exactly -ParameterFilter { $ItemType -eq 'Directory' }
    Should -Invoke -CommandName 'New-Item' -ModuleName 'AdminByRequest' -Times 1 -Exactly -ParameterFilter { $ItemType -eq 'File' -and "$Path" -like '*config.xml' }
    InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { $Script:ABR_Config_Path } | Should -BeLike '*AdminByRequest*PowerShell*config.xml'
  }

  It 'leaves an existing file alone' {
    Mock -CommandName 'Test-Path' -ModuleName 'AdminByRequest' -MockWith { $true }

    InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { Assert-ABRConfig }

    Should -Invoke -CommandName 'New-Item' -ModuleName 'AdminByRequest' -Times 0 -Exactly
    InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { $Script:ABR_Config_Path } | Should -BeLike '*AdminByRequest*PowerShell*config.xml'
  }
}
