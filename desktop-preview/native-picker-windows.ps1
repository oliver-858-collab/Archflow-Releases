param([Parameter(Mandatory=$true)][int]$ProcessId,[Parameter(Mandatory=$true)][string]$FilePath)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,System.Windows.Forms
Add-Type @'
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class NativePicker {
 public delegate bool EnumProc(IntPtr h, IntPtr data);
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc cb,IntPtr data);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h,StringBuilder text,int max);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h,StringBuilder text,int max);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h,out uint pid);
 [DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h,uint cmd);
 [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
 public static long Foreground(){return GetForegroundWindow().ToInt64();}
 public sealed class Window { public long Handle; public string Title; public string Class; public bool Visible; public uint Pid; public uint OwnerPid; }
 public static Window[] List(){ var rows=new List<Window>(); EnumWindows((h,d)=>{ var t=new StringBuilder(512);var c=new StringBuilder(256);GetWindowText(h,t,t.Capacity);GetClassName(h,c,c.Capacity);uint p,op=0;GetWindowThreadProcessId(h,out p);IntPtr owner=GetWindow(h,4);if(owner!=IntPtr.Zero)GetWindowThreadProcessId(owner,out op);rows.Add(new Window{Handle=h.ToInt64(),Title=t.ToString(),Class=c.ToString(),Visible=IsWindowVisible(h),Pid=p,OwnerPid=op});return true;},IntPtr.Zero);return rows.ToArray(); }
}
'@
$p=[System.Windows.Automation.AutomationElement]
$scope=[System.Windows.Automation.TreeScope]
$c=[System.Windows.Automation.PropertyCondition]
$editCondition=$c::new($p::ControlTypeProperty,[System.Windows.Automation.ControlType]::Edit)
$buttonCondition=$c::new($p::ControlTypeProperty,[System.Windows.Automation.ControlType]::Button)
$deadline=[DateTime]::UtcNow.AddSeconds(10)
$chosen=$null
while([DateTime]::UtcNow -lt $deadline){
 $candidates=@()
 $visible=@([NativePicker]::List() | Where-Object {$_.Visible -and ($_.Title -match '(?i)^(save( as| file| a file)?|choose a file|choose file)\.?$' -or (($_.Pid -eq $ProcessId -or $_.OwnerPid -eq $ProcessId) -and $_.Class -eq '#32770'))})
 foreach($w in $visible){
  try{
   $dialog=$p::FromHandle([IntPtr]$w.Handle)
   $edits=@($dialog.FindAll($scope::Descendants,$editCondition) | Where-Object {$_.Current.AutomationId -eq '1001' -or $_.Current.Name -match '(?i)^file name:?$'})
   $buttons=@($dialog.FindAll($scope::Descendants,$buttonCondition) | Where-Object {$_.Current.Name -eq 'Save' -or ($_.Current.AutomationId -eq '1' -and $_.Current.Name -match '(?i)save')})
   if($edits.Count -eq 1 -and $buttons.Count -eq 1){$candidates+=@([pscustomobject]@{Window=$w; Edit=$edits[0]; Button=$buttons[0]})}
  }catch{Write-Output ('Inspect candidate: '+$w.Title+' '+$_.Exception.Message)}
 }
 if($candidates.Count -gt 1){
  Write-Output ('Native Save As candidates, foreground HWND '+[NativePicker]::Foreground())
  foreach($candidate in $candidates){$w=$candidate.Window;Write-Output ('HWND '+$w.Handle+' title '+$w.Title+' class '+$w.Class+' PID '+$w.Pid+' owner '+$w.OwnerPid)}
  $foreground=@($candidates | Where-Object {$_.Window.Handle -eq [NativePicker]::Foreground() -and $_.Window.Title -match '(?i)^save( as| file| a file)?\.?$'})
  if($foreground.Count -eq 1){$candidates=$foreground}
  else {
   $exact=@($candidates | Where-Object {$_.Window.Class -eq '#32770' -and $_.Window.Title -match '(?i)^save( as| file| a file)?\.?$'})
   if($exact.Count -eq 1){$candidates=$exact}
   else { throw 'Ambiguous Save As candidates; no unique foreground or native titled Save As window' }
  }
 }
 if($candidates.Count -eq 1){$chosen=$candidates[0];break}
 Start-Sleep -Milliseconds 300
}
if(!$chosen){
 $windows=@([NativePicker]::List())
 $archflowOwners=@($windows | Where-Object {$_.Visible -and $_.Class -eq 'Chrome_WidgetWin_1' -and $_.Title -match '(?i)\bArchflow$'} | ForEach-Object {$_.Pid})
 Write-Output ('Playwright process '+$ProcessId+'; visible Archflow top-level owner PIDs: '+($archflowOwners -join ','))
 $native=@($windows | Where-Object {$_.Visible -and ($_.OwnerPid -eq $ProcessId -or $archflowOwners -contains $_.OwnerPid) -and $_.Class -eq '#32770' -and $_.Title -match '(?i)^\s*Save\s+As\s*$'})
 if($native.Count -eq 1){
  $w=$native[0]
  Write-Output ('Native owned Windows Save As reached; PID '+$w.Pid+' owner '+$w.OwnerPid+' HWND '+$w.Handle)
  [void][NativePicker]::SetForegroundWindow([IntPtr]$w.Handle)
  Start-Sleep -Milliseconds 250
  if([NativePicker]::Foreground() -ne $w.Handle){throw 'The actual owned Save As dialog cannot receive input'}
  # Explorer brokers the Chromium picker; its accessibility children may be inaccessible.
  # The native keyboard shortcut targets the File name field, not the renderer.
  [System.Windows.Forms.SendKeys]::SendWait('%n')
  if([NativePicker]::Foreground() -ne $w.Handle){throw 'Save As lost focus before path selection'}
  [System.Windows.Forms.SendKeys]::SendWait('^a')
  [System.Windows.Forms.Clipboard]::SetText($FilePath)
  [System.Windows.Forms.SendKeys]::SendWait('^v')
  Start-Sleep -Milliseconds 250
  if([NativePicker]::Foreground() -ne $w.Handle){throw 'Save As lost focus before submission'}
  [System.Windows.Forms.SendKeys]::SendWait('{ENTER}')
  Write-Output 'Native owned Save As keyboard input submitted exact fixture path; file gate still required.'
  exit 0
 }
}
if(!$chosen){[NativePicker]::List() | Where-Object {$_.Visible -or $_.Pid -eq $ProcessId -or $_.OwnerPid -eq $ProcessId} | Format-Table Handle,Title,Class,Visible,Pid,OwnerPid -AutoSize | Out-String | Write-Output;throw 'Actual Windows Save As dialog with File name and Save controls was not found'}
Write-Output ('Actual Windows picker '+$chosen.Window.Title+' PID '+$chosen.Window.Pid+' class '+$chosen.Window.Class)
$chosen.Edit.SetFocus()
$chosen.Edit.GetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern).SetValue($FilePath)
$chosen.Button.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
Write-Output 'Native Windows picker submitted the exact path.'





