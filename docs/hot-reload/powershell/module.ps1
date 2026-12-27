# Does Import-Module -Force keep the variables of a module?
Copy-Item module/v1.psm1 counter.psm1
Import-Module ./counter.psm1
$null = Step-Counter; $null = Step-Counter
Copy-Item module/v2.psm1 counter.psm1 -Force
Import-Module ./counter.psm1 -Force
Step-Counter
