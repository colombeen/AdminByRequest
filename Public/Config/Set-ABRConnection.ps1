<#
    .SYNOPSIS
      Define connection information

    .DESCRIPTION
      Define connection information: API key and region

    .PARAMETER APIKey
      The API key that will be used for authentication

    .PARAMETER Region
      The region (data center) where your Admin by Request tenant is hosted: EU-NL (Netherlands), US-East, UK, EU-DE (Germany), US-West or AS (Asia)
      The older names EU (same as EU-NL) and US (same as US-East) are still accepted
      The portal shows the API prefix (dc1api to dc6api) for your tenant under Settings > Tenant Settings > Data > API Keys

    .PARAMETER UserMail
      The e-mail address for a known user in the Admin by Request portal. If not a match this will be ignored

    .EXAMPLE
      PS C:\> Set-ABRConnection -APIKey '01234A56-7890-1B23-CDEF-4567890GH12I' -Region EU-NL
      Set the API key from the portal and set the region to Europe (Netherlands)

    .EXAMPLE
      PS C:\> Set-ABRConnection -APIKey '01234A56-7890-1B23-CDEF-4567890GH12I' -Region US-East -UserMail 'John.Doe@company.tld'
      Set the API key and usermail from the portal and set the region to US East
#>
Function Set-ABRConnection
{
  Param
  (
    [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, Position = 0)]
    [ValidateNotNullOrEmpty()]
    [string]
    $APIKey,

    [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, Position = 1)]
    [ValidateSet('EU-NL', 'US-East', 'UK', 'EU-DE', 'US-West', 'AS', 'EU', 'US')]
    [string]
    $Region,

    [Parameter(ValueFromPipelineByPropertyName = $true, Position = 2)]
    [AllowNull()]
    [AllowEmptyString()]
    [string]
    $UserMail = $null
  )

  Process
  {
    $URL = $null

    Switch ($Region)
    {
      { $_ -in 'US-East', 'US' }
      {
        $URL = 'https://dc2api.adminbyrequest.com'
        Break
      }

      { $_ -in 'EU-NL', 'EU' }
      {
        $URL = 'https://dc1api.adminbyrequest.com'
        Break
      }

      'UK'
      {
        $URL = 'https://dc3api.adminbyrequest.com'
        Break
      }

      'EU-DE'
      {
        $URL = 'https://dc4api.adminbyrequest.com'
        Break
      }

      'US-West'
      {
        $URL = 'https://dc5api.adminbyrequest.com'
        Break
      }

      'AS'
      {
        $URL = 'https://dc6api.adminbyrequest.com'
        Break
      }

      Default
      {
        Throw ('The region {0} isn''t defined' -f $_)
      }
    }

    $Script:ABR_API_Key = $APIKey
    $Script:ABR_API_URL = $URL
    $Script:ABR_API_User = $UserMail

    # Never show the API key in the verbose output
    Get-Variable -Scope Script -Name 'ABR*' | ForEach-Object {
      $Value = If ($_.Name -eq 'ABR_API_Key') { '********' } Else { $_.Value }
      Write-Verbose -Message ('{0} => {1}' -f $_.Name, $Value)
    }
  }
}