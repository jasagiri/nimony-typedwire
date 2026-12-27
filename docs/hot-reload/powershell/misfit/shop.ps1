class Cart {
    [string]$Price = "five"
    [int]$Discount = 7
}

# Two counters that this file starts at 0: a plain assignment, and ??=, which assigns only to a
# variable that is still null.
$global:plain = 0
$global:kept ??= 0

function global:New-Cart { [Cart]::new() }
function global:Get-Word { 'misfit' }

# Never returns.
function global:Invoke-Loop {
    while ($true) {
        $global:count++
        $global:plain++
        $global:kept++
        $fresh = New-Cart
        $names = $global:cart.PSObject.Properties.Name -join ','
        "T pid=$PID word=$(Get-Word) body=new count=$global:count own=$global:plain kept=$global:kept price=$($global:cart.Price) type=$($global:cart.Price.GetType().Name) old=$names fresh=$($fresh.PSObject.Properties.Name -join ',') freshtype=$($fresh.Price.GetType().Name)"
        Start-Sleep -Milliseconds 100
    }
}
