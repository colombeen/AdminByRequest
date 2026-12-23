<#
    .SYNOPSIS
      Query the API

    .DESCRIPTION
      Query the API service from Admin by Request

    .PARAMETER URI
      The specific URI that you want to target

    .PARAMETER Method
      The rest method required for the query (GET, POST, PUT, DELETE, ...)

    .PARAMETER Body
      The body that accompanies the POST method query

    .PARAMETER Headers
      The headers required to authenticate, enrich or filter the query

    .PARAMETER Timeout
      The timeout setting for retrieving data from the API

    .PARAMETER ContentType
      The content type of the body. When omitted, the default of Invoke-RestMethod is used

    .EXAMPLE
      PS C:\> Invoke-ABRRequest -URI '/requests' -Method 'Get' -Headers @{ status = 'Denied' }

    .EXAMPLE
      PS C:\> Invoke-ABRRequest -URI '/inventory/1234567/owner' -Method 'Post' -Body $Json -ContentType 'application/json'
#>
Function Invoke-ABRRequest
{
  [CmdletBinding()]
  Param
  (
    [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, Position = 0)]
    [ValidateNotNullOrEmpty()]
    [string]
    $URI,

    [Parameter(ValueFromPipelineByPropertyName = $true, Position = 1)]
    [ValidateNotNullOrEmpty()]
    [Microsoft.PowerShell.Commands.WebRequestMethod]
    $Method = 'Get',

    [Parameter(ValueFromPipelineByPropertyName = $true, Position = 2)]
    [ValidateNotNullOrEmpty()]
    [object]
    $Body,

    [Parameter(ValueFromPipelineByPropertyName = $true, Position = 3)]
    [ValidateNotNullOrEmpty()]
    [hashtable]
    $Headers,

    [Parameter(ValueFromPipelineByPropertyName = $true, Position = 4)]
    [ValidateNotNullOrEmpty()]
    [int32]
    $Timeout = 0,

    [Parameter(ValueFromPipelineByPropertyName = $true, Position = 5)]
    [ValidateNotNullOrEmpty()]
    [string]
    $ContentType
  )

  Process
  {
    #region Connection Requirements
    If ($null -eq $Script:ABR_API_URL)
    {
      Throw 'Missing connection information. You need to setup the connection settings first by using the Set-ABRConnection function or store the connection information by using the Add-ABRConfig function.'
    }

    If ($PSBoundParameters.ContainsKey('Headers'))
    {
      If (-not $Headers.ContainsKey('apikey'))
      {
        $Headers.Add('apikey', $Script:ABR_API_key)
      }
    }
    Else
    {
      $Headers = @{
        apikey = $Script:ABR_API_key
      }
    }
    #endregion

    #region Verbose headers (never show the API key)
    $Headers.GetEnumerator() | ForEach-Object {
      $Value = If ($_.Key -eq 'apikey') { '********' } Else { $_.Value }
      Write-Verbose -Message ('{0} => {1}' -f $_.Key, $Value)
    }
    #endregion

    #region Splat
    $ABR_InvokeRestMethod_Splat = @{
      Method     = $Method
      Headers    = $Headers
      TimeoutSec = $Timeout
      URI        = $Script:ABR_API_URL + $URI
    }
    #endregion

    #region Body check
    If ($PSBoundParameters.ContainsKey('Body'))
    {
      $ABR_InvokeRestMethod_Splat.Add('Body', $Body)
    }
    #endregion

    #region Content type check
    If ($PSBoundParameters.ContainsKey('ContentType'))
    {
      $ABR_InvokeRestMethod_Splat.Add('ContentType', $ContentType)
    }
    #endregion

    #region Query API
    $Result = Invoke-RestMethod @ABR_InvokeRestMethod_Splat
    $Result
    #endregion
  }
}