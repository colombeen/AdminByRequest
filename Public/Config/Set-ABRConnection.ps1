<#
    .SYNOPSIS
      Define connection information

    .DESCRIPTION
      Define connection information: API key and region

    .PARAMETER APIKey
      The API key that will be used for authentication

    .PARAMETER Region
      The region (data center) where your Admin by Request tenant is hosted: EU (Netherlands), US (US East), UK, DE (Germany), USWest or Asia
      The portal shows the API prefix (dc1api to dc6api) for your tenant under Settings > Tenant Settings > Data > API Keys

    .PARAMETER UserMail
      The e-mail address for a known user in the Admin by Request portal. If not a match this will be ignored

    .EXAMPLE
      PS C:\> Set-ABRConnection -APIKey '01234A56-7890-1B23-CDEF-4567890GH12I' -Region EU
      Set the API key from the portal and set the region to europe

    .EXAMPLE
      PS C:\> Set-ABRConnection -APIKey '01234A56-7890-1B23-CDEF-4567890GH12I' -Region US -UserMail 'John.Doe@company.tld'
      Set the API key and usermail from the portal and set the region to the US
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
    [ValidateSet('EU', 'US', 'UK', 'DE', 'USWest', 'Asia')]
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
      'US'
      {
        $URL = 'https://dc2api.adminbyrequest.com'
        Break
      }

      'EU'
      {
        $URL = 'https://dc1api.adminbyrequest.com'
        Break
      }

      'UK'
      {
        $URL = 'https://dc3api.adminbyrequest.com'
        Break
      }

      'DE'
      {
        $URL = 'https://dc4api.adminbyrequest.com'
        Break
      }

      'USWest'
      {
        $URL = 'https://dc5api.adminbyrequest.com'
        Break
      }

      'Asia'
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

    Get-Variable -Scope Script -Name 'ABR*' | ForEach-Object { Write-Verbose -Message ('{0} => {1}' -f $_.Name, $_.Value) }
  }
}