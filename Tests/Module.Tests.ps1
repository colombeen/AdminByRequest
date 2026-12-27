BeforeDiscovery {
  $Root = Split-Path -Path $PSScriptRoot -Parent
  $PublicFunctions = @(Get-ChildItem -Path (Join-Path -Path $Root -ChildPath 'Public') -Filter '*.ps1' -Recurse | ForEach-Object { @{ Name = $_.BaseName } })
  $ScriptFiles = @(Get-ChildItem -Path (Join-Path -Path $Root -ChildPath 'Public'), (Join-Path -Path $Root -ChildPath 'Private') -Filter '*.ps1' -Recurse | ForEach-Object { @{ Name = $_.Name; Path = $_.FullName } })
}

BeforeAll {
  . (Join-Path -Path $PSScriptRoot -ChildPath 'Initialize-ABRTest.ps1')

  $Root = Split-Path -Path $PSScriptRoot -Parent
  $ManifestPath = Join-Path -Path $Root -ChildPath 'AdminByRequest.psd1'
}

Describe 'Module manifest' {
  It 'is valid' {
    { Test-ModuleManifest -Path $ManifestPath -ErrorAction Stop } | Should -Not -Throw
  }

  It 'has the information that the PowerShell Gallery needs' {
    $Manifest = Test-ModuleManifest -Path $ManifestPath

    $Manifest.Author | Should -Not -BeNullOrEmpty
    $Manifest.Description | Should -Not -BeNullOrEmpty
    $Manifest.LicenseUri | Should -Not -BeNullOrEmpty
    $Manifest.ProjectUri | Should -Not -BeNullOrEmpty
  }

  It 'has release notes for the current version' {
    $Manifest = Test-ModuleManifest -Path $ManifestPath

    $Manifest.ReleaseNotes | Should -Match ('(?m)^v{0}\b' -f [regex]::Escape($Manifest.Version.ToString()))
  }

  It 'lists exactly the functions in the Public folder' {
    $Files = Get-ChildItem -Path (Join-Path -Path $Root -ChildPath 'Public') -Filter '*.ps1' -Recurse | Select-Object -ExpandProperty BaseName | Sort-Object
    $Listed = (Import-PowerShellDataFile -Path $ManifestPath).FunctionsToExport | Sort-Object

    $Listed | Should -Be $Files
  }
}

Describe 'Script file <Name>' -ForEach $ScriptFiles {
  It 'has no syntax errors' {
    $Errors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$null, [ref]$Errors) | Out-Null

    $Errors | Should -BeNullOrEmpty
  }
}

Describe 'Exported functions' {
  It 'does not export the private functions' {
    $Exported = (Get-Module -Name 'AdminByRequest').ExportedFunctions.Keys

    $Exported | Should -Not -Contain 'Invoke-ABRRequest'
    $Exported | Should -Not -Contain 'Assert-ABRConfig'
  }

  Context '<Name>' -ForEach $PublicFunctions {
    It 'is exported' {
      (Get-Module -Name 'AdminByRequest').ExportedFunctions.Keys | Should -Contain $Name
    }

    It 'has help with a synopsis, a description and an example' {
      $Help = Get-Help -Name $Name -Full

      $Help.Description | Should -Not -BeNullOrEmpty
      $Help.Examples.Example | Should -Not -BeNullOrEmpty
      # Without comment based help, the synopsis is the generated syntax
      $Help.Synopsis | Should -Not -Match ([regex]::Escape($Name))
    }

    It 'has help for every parameter' {
      $Common = [System.Management.Automation.PSCmdlet]::CommonParameters + [System.Management.Automation.PSCmdlet]::OptionalCommonParameters
      $Parameters = (Get-Command -Name $Name -Module 'AdminByRequest').Parameters.Keys | Where-Object { $_ -notin $Common }
      $Help = Get-Help -Name $Name -Full

      $Missing = $Parameters | Where-Object {
        $Parameter = $_
        -not ($Help.Parameters.Parameter | Where-Object { $_.Name -eq $Parameter }).Description
      }

      $Missing | Should -BeNullOrEmpty
    }
  }
}
