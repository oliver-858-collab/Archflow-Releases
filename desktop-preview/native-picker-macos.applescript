on run argv
	set targetPid to (item 1 of argv) as integer
	set targetFolder to item 2 of argv
	set targetName to item 3 of argv
	tell application "System Events"
		set appProcess to first application process whose unix id is targetPid
		set frontmost of appProcess to true
		set foundPanel to false
		repeat 70 times
			tell appProcess
				try
					if exists sheet 1 of window 1 then
						set foundPanel to true
					else if exists window 1 then
						set foundPanel to (subrole of window 1 is "AXDialog")
					end if
				end try
			end tell
			if foundPanel then exit repeat
			delay 0.5
		end repeat
		if not foundPanel then error "Actual macOS Save As system panel not found"
		tell appProcess
			-- Set the Save As filename before changing folder.
			try
				set panelRef to sheet 1 of window 1
				set panelName to name of panelRef
				try
					set focused of text field 1 of panelRef to true
				end try
			on error
				set panelRef to window 1
				set panelName to name of panelRef
				try
					set focused of text field 1 of panelRef to true
				end try
			end try
			keystroke "a" using command down
			keystroke targetName
			delay 0.5
			-- Verify the filename in the actual Save As text field where exposed.
			try
				log (value of text field 1 of panelRef)
			end try
			keystroke "g" using {command down, shift down}
			delay 0.8
			keystroke targetFolder
			delay 1
			key code 36
			delay 1.2
			-- Click the actual Save button; if the folder dialog is still open,
			-- confirm it first, then reacquire the parent Save panel.
			try
				click button "Save" of panelRef
			on error
				key code 36
				delay 1.2
				try
					click button "Save" of sheet 1 of window 1
				on error
					click button "Save" of window 1
				end try
			end try
		end tell
	end tell
	return "Actual macOS file picker confirmed: " & panelName
end run

