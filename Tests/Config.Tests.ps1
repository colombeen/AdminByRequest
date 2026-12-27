BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')

  Function Get-RealConfigHash
  {
    If ($RealConfigPath -and (Test-Path -Path $RealConfigPath))
    {
      (Get-FileHash -Path $RealConfigPath).Hash
    }
  }

  $RealConfigHash = Get-RealConfigHash
}

Describe 'Set-ABRConnection' {
  BeforeEach {
    Reset-ABRTestState
  }

  It 'uses <Url> for region <Region>' -ForEach @(
    @{ Region = 'EU-NL'; Url = 'https://dc1api.adminbyrequest.com' }
    @{ Region = 'US-East'; Url = 'https://dc2api.adminbyrequest.com' }
    @{ Region = 'UK'; Url = 'https://dc3api.adminbyrequest.com' }
    @{ Region = 'EU-DE'; Url = 'https://dc4api.adminbyrequest.com' }
    @{ Region = 'US-West'; Url = 'https://dc5api.adminbyrequest.com' }
    @{ Region = 'AS'; Url = 'https://dc6api.adminbyrequest.com' }
    @{ Region = 'EU'; Url = 'https://dc1api.adminbyrequest.com' }
    @{ Region = 'US'; Url = 'https://dc2api.adminbyrequest.com' }
  ) {
    Set-ABRConnection -APIKey 'key-1' -Region $Region

    (Get-ABRTestConnection).URL | Should -Be $Url
  }

  It 'stores the API key and the UserMail' {
    Set-ABRConnection -APIKey 'key-1' -Region 'EU-NL' -UserMail 'john.doe@company.tld'

    $Connection = Get-ABRTestConnection
    $Connection.APIKey | Should -Be 'key-1'
    $Connection.UserMail | Should -Be 'john.doe@company.tld'
  }

  It 'clears the UserMail when it is not given' {
    Set-ABRConnection -APIKey 'key-1' -Region 'EU-NL' -UserMail 'john.doe@company.tld'
    Set-ABRConnection -APIKey 'key-1' -Region 'EU-NL'

    (Get-ABRTestConnection).UserMail | Should -BeNullOrEmpty
  }

  It 'rejects an unknown region' {
    { Set-ABRConnection -APIKey 'key-1' -Region 'Mars' } | Should -Throw
  }

  It 'never shows the API key in the verbose output' {
    $Verbose = @(Set-ABRConnection -APIKey 'key-1' -Region 'EU-NL' -Verbose 4>&1 | ForEach-Object { "$_" }) -join "`n"

    $Verbose | Should -Match 'ABR_API_URL => https://dc1api'
    $Verbose | Should -Not -Match 'key-1'
  }
}

Describe 'Saved configs' {
  BeforeEach {
    Reset-ABRTestState
  }

  Context 'Add-ABRConfig' {
    It 'saves every value' {
      Add-ABRConfig -Name 'Company' -APIKey 'key-1' -Region 'UK' -UserMail 'john.doe@company.tld'

      $Config = @(Get-ABRConfig)
      $Config.Count | Should -Be 1
      $Config[0].Name | Should -Be 'Company'
      $Config[0].APIKey | Should -Be 'key-1'
      $Config[0].Region | Should -Be 'UK'
      $Config[0].UserMail | Should -Be 'john.doe@company.tld'
    }

    It 'makes the first config the default, but not the second' {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL'
      Add-ABRConfig -Name 'Two' -APIKey 'key-2' -Region 'US-East'

      (Get-ABRConfig -Name 'One').Default | Should -BeTrue
      (Get-ABRConfig -Name 'Two').Default | Should -BeFalse
    }

    It 'moves the default with -Default' {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL'
      Add-ABRConfig -Name 'Two' -APIKey 'key-2' -Region 'US-East' -Default

      (Get-ABRConfig -Name 'One').Default | Should -BeFalse
      (Get-ABRConfig -Name 'Two').Default | Should -BeTrue
    }

    It 'rejects a name that is already in use and keeps the saved config' {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL'

      { Add-ABRConfig -Name 'One' -APIKey 'key-2' -Region 'US-East' } | Should -Throw -ExpectedMessage '*already in use*'
      (Get-ABRConfig -Name 'One').APIKey | Should -Be 'key-1'
    }

    It 'saves the API key as a secure string' {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL'

      (Import-Clixml -Path $TestConfigPath).APIKey | Should -BeOfType ([securestring])
    }

    It 'saves nothing with -WhatIf' {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL' -WhatIf

      Get-ABRConfig | Should -BeNullOrEmpty
    }
  }

  Context 'Get-ABRConfig' {
    It 'returns nothing when nothing is saved' {
      Get-ABRConfig | Should -BeNullOrEmpty
    }

    It 'filters by name with wildcards' {
      Add-ABRConfig -Name 'Company 1' -APIKey 'key-1' -Region 'EU-NL'
      Add-ABRConfig -Name 'Company 2' -APIKey 'key-2' -Region 'US-East'
      Add-ABRConfig -Name 'Other' -APIKey 'key-3' -Region 'UK'

      @(Get-ABRConfig).Count | Should -Be 3
      (Get-ABRConfig -Name 'Company 2').APIKey | Should -Be 'key-2'
      (Get-ABRConfig -Name 'Company*').Name | Should -Be @('Company 1', 'Company 2')
    }
  }

  Context 'Set-ABRConfig' {
    BeforeEach {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL' -UserMail 'one@company.tld'
      Add-ABRConfig -Name 'Two' -APIKey 'key-2' -Region 'US-East'
    }

    It 'changes only the given values' {
      Set-ABRConfig -Name 'One' -APIKey 'key-new' -Confirm:$false

      $Config = Get-ABRConfig -Name 'One'
      $Config.APIKey | Should -Be 'key-new'
      $Config.Region | Should -Be 'EU-NL'
      $Config.UserMail | Should -Be 'one@company.tld'
      $Config.Default | Should -BeTrue
      (Get-ABRConfig -Name 'Two').APIKey | Should -Be 'key-2'
    }

    It 'changes the name, region and UserMail' {
      Set-ABRConfig -Name 'One' -NewName 'Three' -Region 'AS' -UserMail 'new@company.tld' -Confirm:$false

      Get-ABRConfig -Name 'One' | Should -BeNullOrEmpty
      $Config = Get-ABRConfig -Name 'Three'
      $Config.Region | Should -Be 'AS'
      $Config.UserMail | Should -Be 'new@company.tld'
    }

    It 'moves the default with -Default' {
      Set-ABRConfig -Name 'Two' -Default -Confirm:$false

      (Get-ABRConfig -Name 'One').Default | Should -BeFalse
      (Get-ABRConfig -Name 'Two').Default | Should -BeTrue
    }

    It 'rejects a new name that is already in use' {
      { Set-ABRConfig -Name 'One' -NewName 'Two' -Confirm:$false } | Should -Throw -ExpectedMessage '*already in use*'
      (Get-ABRConfig).Name | Should -Be @('One', 'Two')
    }

    It 'changes nothing with -WhatIf' {
      Set-ABRConfig -Name 'One' -APIKey 'key-new' -WhatIf

      (Get-ABRConfig -Name 'One').APIKey | Should -Be 'key-1'
    }
  }

  Context 'Remove-ABRConfig' {
    BeforeEach {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL'
      Add-ABRConfig -Name 'Two' -APIKey 'key-2' -Region 'US-East'
      Add-ABRConfig -Name 'Three' -APIKey 'key-3' -Region 'UK'
    }

    It 'removes only the given config' {
      Remove-ABRConfig -Name 'Two' -Confirm:$false

      (Get-ABRConfig).Name | Should -Be @('One', 'Three')
      (Get-ABRConfig -Name 'Three').APIKey | Should -Be 'key-3'
    }

    It 'removes several configs from the pipeline' {
      Get-ABRConfig -Name 'T*' | Remove-ABRConfig -Confirm:$false

      (Get-ABRConfig).Name | Should -Be 'One'
    }

    It 'can remove the last config' {
      Remove-ABRConfig -Name 'One', 'Two', 'Three' -Confirm:$false

      Get-ABRConfig | Should -BeNullOrEmpty
    }

    It 'ignores an unknown name' {
      Remove-ABRConfig -Name 'Unknown' -Confirm:$false

      @(Get-ABRConfig).Count | Should -Be 3
    }

    It 'removes nothing with -WhatIf' {
      Remove-ABRConfig -Name 'One', 'Two', 'Three' -WhatIf

      @(Get-ABRConfig).Count | Should -Be 3
    }
  }

  Context 'Select-ABRConfig' {
    It 'loads the default config' {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL'
      Add-ABRConfig -Name 'Two' -APIKey 'key-2' -Region 'US-East' -UserMail 'two@company.tld' -Default

      Select-ABRConfig

      $Connection = Get-ABRTestConnection
      $Connection.APIKey | Should -Be 'key-2'
      $Connection.URL | Should -Be 'https://dc2api.adminbyrequest.com'
      $Connection.UserMail | Should -Be 'two@company.tld'
    }

    It 'loads a config by name' {
      Add-ABRConfig -Name 'One' -APIKey 'key-1' -Region 'EU-NL'
      Add-ABRConfig -Name 'Two' -APIKey 'key-2' -Region 'EU-DE'

      Select-ABRConfig -Name 'Two'

      $Connection = Get-ABRTestConnection
      $Connection.APIKey | Should -Be 'key-2'
      $Connection.URL | Should -Be 'https://dc4api.adminbyrequest.com'
    }

    It 'fails when the config does not exist and keeps the current connection' {
      { Select-ABRConfig -Name 'Unknown' } | Should -Throw -ExpectedMessage 'No config to load'
      (Get-ABRTestConnection).APIKey | Should -Be 'test-api-key'
    }

    It 'fails when nothing is saved' {
      { Select-ABRConfig } | Should -Throw -ExpectedMessage 'No config to load'
    }
  }
}

Describe 'Your own config file' {
  It 'is not changed by these tests' {
    Get-RealConfigHash | Should -Be $RealConfigHash
  }
}
