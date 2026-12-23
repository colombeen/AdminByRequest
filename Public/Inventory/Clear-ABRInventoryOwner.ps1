<#
    .SYNOPSIS
      Clear the device owner of a computer

    .DESCRIPTION
      Remove the device owner from a computer in the inventory by id or computer name. Nothing happens if the computer has no owner. Returns true when the request succeeds

    .PARAMETER Id
      Clear the owner of one computer by id

    .PARAMETER ComputerName
      Clear the owner of one computer by computer name

    .EXAMPLE
      PS C:\> Clear-ABRInventoryOwner -Id 1234567
      Clear the owner of the computer with Id 1234567

    .EXAMPLE
      PS C:\> Clear-ABRInventoryOwner -ComputerName $env:ComputerName
      Clear the owner of the current computer by name

    .EXAMPLE
      PS C:\> Get-ABRInventory -Id 1234567 | Clear-ABRInventoryOwner
      Clear the owner of a computer by using pipeline support
#>
Function Clear-ABRInventoryOwner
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
    $ComputerName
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

    $InvokeABRRequest_Splat = @{
      Method = 'Delete'
      URI    = $URL
    }

    If ($PSCmdlet.ShouldProcess($Device, 'Clear owner'))
    {
      Invoke-ABRRequest @InvokeABRRequest_Splat
    }
  }
}