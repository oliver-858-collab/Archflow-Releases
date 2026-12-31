param([Parameter(Mandatory=$true)][int]$ProcessId, [Parameter(Mandatory=$true)][string]$FilePath)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
$p=[System.Windows.Automation.AutomationElement]
$scope=[System.Windows.Automation.TreeScope]
$c=[System.Windows.Automation.PropertyCondition]
$and=[System.Windows.Automation.AndCondition]
$pidCondition=$c::new($p::ProcessIdProperty,$ProcessId)
$dlgCondition=$c::new($p::ClassNameProperty,'#32770')
$condition=$and::new($pidCondition,$dlgCondition)
$deadline=[DateTime]::UtcNow.AddSeconds(35)
$dialog=$null
while ([DateTime]::UtcNow -lt $deadline) {
  $windows=$p::RootElement.FindAll($scope::Descendants,$condition)
  foreach($w in $windows) {
    if ($w.Current.Name -match '(?i)^save( as)?$' -and !$w.Current.IsOffscreen) { $dialog=$w; break }
  }
  if($null -ne $dialog){break}
  Start-Sleep -Milliseconds 300
}
if($null -eq $dialog){throw "Real Save As system picker not found for installed app PID $ProcessId"}
Write-Output "Actual Windows file picker: $($dialog.Current.Name)"
$editCondition=$and::new($c::new($p::AutomationIdProperty,'1001'),$c::new($p::ControlTypeProperty,[System.Windows.Automation.ControlType]::Edit))
$edit=$dialog.FindFirst($scope::Descendants,$editCondition)
if($null -eq $edit){
  $edit=$dialog.FindFirst($scope::Descendants,$and::new($c::new($p::ControlTypeProperty,[System.Windows.Automation.ControlType]::Edit),$c::new($p::NameProperty,'File name:')))
}
if($null -eq $edit){throw 'File name field missing'}
$edit.SetFocus()
$edit.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue($FilePath)
$button=$dialog.FindFirst($scope::Descendants,$and::new($c::new($p::AutomationIdProperty,'1'),$c::new($p::ControlTypeProperty,[System.Windows.Automation.ControlType]::Button)))
if($null -eq $button){throw 'Save button missing'}
$button.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
Write-Output 'Native picker submitted the exact path.'

