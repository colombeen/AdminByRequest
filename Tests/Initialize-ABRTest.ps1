<#
    .SYNOPSIS
      Shared setup for the Pester tests

    .DESCRIPTION
      Dot-source this file in the BeforeAll block of every test file. It makes sure that the tests can never
      reach the real API or change your saved config:
        - the module is loaded from this repository, not from an installed version
        - the config path is redirected to a temporary file
        - the connection information is replaced with fake values
        - Invoke-RestMethod is mocked and returns a description of the call it received
#>

# Load the module from this repository
Get-Module -Name 'AdminByRequest' -All | Remove-Module -Force
Import-Module -Name (Join-Path -Path (Split-Path -Path $PSScriptRoot -Parent) -ChildPath 'AdminByRequest.psd1') -Force -ErrorAction Stop

# Keep the path of the real config file, so a test can check that it isn't changed
$RealConfigPath = InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock { $Script:ABR_Config_Path }

$TestConfigPath = Join-Path -Path $TestDrive -ChildPath 'config.xml'

# Put the module in a known state: an empty config file and a fake connection without a UserMail
Function Reset-ABRTestState
{
  Set-Content -Path $TestConfigPath -Value ''

  InModuleScope -ModuleName 'AdminByRequest' -Parameters @{ Path = $TestConfigPath } -ScriptBlock {
    Param ($Path)

    $Script:ABR_Config_Path = $Path
    $Script:ABR_API_Key = 'test-api-key'
    $Script:ABR_API_URL = 'https://api.test'
    $Script:ABR_API_User = $null
  }
}

# Get the connection information that is currently loaded in the module
Function Get-ABRTestConnection
{
  InModuleScope -ModuleName 'AdminByRequest' -ScriptBlock {
    [PSCustomObject]@{
      APIKey   = $Script:ABR_API_Key
      URL      = $Script:ABR_API_URL
      UserMail = $Script:ABR_API_User
    }
  }
}

# Write headers as sorted text without the API key, so all of them can be compared at once: 'last=5;status=denied'
Function ConvertTo-HeaderText
{
  Param ($Headers)

  @($Headers.Keys | Where-Object { $_ -ne 'apikey' } | Sort-Object | ForEach-Object { '{0}={1}' -f $_, $Headers[$_] }) -join ';'
}

Reset-ABRTestState

Mock -CommandName 'Invoke-RestMethod' -ModuleName 'AdminByRequest' -MockWith {
  # PowerShell 7.4 renamed TimeoutSec to ConnectionTimeoutSeconds and kept the old name as an alias
  $TimeoutName = @('TimeoutSec', 'ConnectionTimeoutSeconds') | Where-Object { $PesterBoundParameters.ContainsKey($_) }

  [PSCustomObject]@{
    Method      = [string]$PesterBoundParameters['Method']
    Uri         = $PesterBoundParameters['Uri'].OriginalString
    Headers     = $PesterBoundParameters['Headers']
    Body        = $PesterBoundParameters['Body']
    ContentType = $PesterBoundParameters['ContentType']
    TimeoutSec  = If ($TimeoutName) { $PesterBoundParameters[$TimeoutName] }
  }
}
