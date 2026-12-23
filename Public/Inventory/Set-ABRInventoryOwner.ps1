<#
    .SYNOPSIS
      Set the device owner of a computer

    .DESCRIPTION
      Set the device owner of a computer in the inventory by id or computer name. If the computer already has an owner, that owner is replaced. Returns true when the request succeeds

    .PARAMETER Id
      Set the owner of one computer by id

    .PARAMETER ComputerName
      Set the owner of one computer by computer name

    .PARAMETER Sid
      The security identifier (SID) of the new owner

    .PARAMETER AccountName
      The account name (login name) of the new owner

    .PARAMETER FullName
      The full name of the new owner

    .EXAMPLE
      PS C:\> Set-ABRInventoryOwner -Id 1234567 -Sid 'S-1-5-21-1111111111-2222222222-3333333333-1001' -AccountName 'jdoe' -FullName 'John Doe'
      Set John Doe as the owner of the computer with Id 1234567

    .EXAMPLE
      PS C:\> Set-ABRInventoryOwner -ComputerName $env:ComputerName -Sid 'S-1-5-21-1111111111-2222222222-3333333333-1001' -AccountName 'jdoe' -FullName 'John Doe'
      Set John Doe as the owner of the current computer by name

    .EXAMPLE
      PS C:\> Get-ABRInventory -Id 1234567 | Set-ABRInventoryOwner -Sid 'S-1-5-21-1111111111-2222222222-3333333333-1001' -AccountName 'jdoe' -FullName 'John Doe'
      Set the owner of a computer by using pipeline support
#>
Function Set-ABRInventoryOwner
{
  [CmdletBinding(DefaultParameterSetName = 'Id', ConfirmImpact = 'High', SupportsShouldProcess = $true)]
  Param
  (
    [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'Id', Position = 0)]
    [ValidateRange(1, 2147483647)]
    [int]
    $Id,

    [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'Computer', Position = 0)]
    [ValidateNotNullOrEmpty()]
    [string]
    $ComputerName,

    [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, Position = 1)]
    [ValidateNotNullOrEmpty()]
    [string]
    $Sid,

    [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, Position = 2)]
    [ValidateNotNullOrEmpty()]
    [string]
    $AccountName,

    [Parameter(Mandatory = $true, ValueFromPipelineByPropertyName = $true, Position = 3)]
    [ValidateNotNullOrEmpty()]
    [string]
    $FullName
  )

  Process
  {
    $URL = '/inventory'
    $Device = $null

    Switch ($PSCmdlet.ParameterSetName)
    {
      'Id'
      {
        $URL += '/{0}/owner' -f $Id
        $Device = 'Id {0}' -f $Id
        Break
      }

      'Computer'
      {
        $URL += '/{0}/owner' -f ([System.Uri]::EscapeDataString($ComputerName))
        $Device = 'ComputerName {0}' -f $ComputerName
        Break
      }
    }

    $Body = [ordered]@{
      sid         = $Sid
      accountName = $AccountName
      fullName    = $FullName
    } | ConvertTo-Json

    # Send the body as UTF-8 bytes, because Windows PowerShell 5.1 would otherwise corrupt accented characters
    $InvokeABRRequest_Splat = @{
      Method      = 'Post'
      URI         = $URL
      Body        = [System.Text.Encoding]::UTF8.GetBytes($Body)
      ContentType = 'application/json'
    }

    If ($PSCmdlet.ShouldProcess($Device, ('Set owner to {0}' -f $AccountName)))
    {
      Invoke-ABRRequest @InvokeABRRequest_Splat
    }
  }
}