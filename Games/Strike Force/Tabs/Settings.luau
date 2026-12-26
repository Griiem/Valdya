-- Tabs/Settings.luau
-- Uses the "Settings" tab created by the main loader AFTER the game loads (that is why it is
-- always last). We wait for Valdya.Tabs.Settings to appear and fill it in. If it never shows
-- up (10s), we create our own.

local Valdya = getgenv().Valdya
local F = Valdya.Functions
local Utils = F.Utils

local function build(Tab)
	-- ===== Rage =====
	Tab:Section({ Title = "Rage" })
	local left, right = Utils.columns(Tab)

	Utils.toggle(
		left,
		"RAGE MODE",
		"RageEnabled",
		"Turns on aimbot (Rage level, instant), flick, anti-recoil, spray control, bhop, snap tap, counter-strafe, ping compensation and ESP. Turning it off restores everything",
		function(state)
			F.Rage.Set(state)
			Utils.refreshElements()
		end
	)
	Utils.toggle(left, "Spinbot", "RageSpin", "Spins your character (only while Rage Mode is on)")
	Utils.dropdown(left, "Spin Mode", "SpinMode", { "Spin", "Jitter" })

	Utils.slider(right, "Spin Speed (deg/s)", "SpinSpeed", 90, 5000, 30)

	-- ===== Ping =====
	Tab:Section({ Title = "Ping" })
	local pLeft, pRight = Utils.columns(Tab)

	Utils.toggle(pLeft, "Ping Compensation", "PingComp", "Aims ahead of moving targets based on your ping", function(state)
		if not state then
			table.clear(Valdya.State.Tracks)
		end
	end)
	pLeft:Button({
		Title = "Show Current Ping",
		Callback = function()
			Utils.notify("Ping", string.format(
				"Ping: %d ms | Lead: %d ms",
				math.floor(Valdya.State.Ping + 0.5),
				math.floor(F.Targeting.GetLeadTime() * 1000 + 0.5)
			), 3)
		end,
	})
	Utils.slider(pRight, "Prediction Strength (%)", "PredictionStrength", 0, 300, 5, "100% = half your ping. Lower it if shots land ahead of the target")

	-- ===== Config =====
	Tab:Section({ Title = "Config" })
	local cLeft, cRight = Utils.columns(Tab)

	cLeft:Button({
		Title = "Save Config",
		Desc = "Also saves by itself when you leave the game or close the script",
		Callback = function()
			local ok = F.Config.Save()
			Utils.notify(
				ok and "Config Saved" or "Save Failed",
				ok and "Your settings were saved." or "Your executor does not support writefile.",
				3
			)
		end,
	})
	cRight:Button({
		Title = "Delete Saved Config",
		Desc = "Current settings stay active until you unload",
		Callback = function()
			local ok = F.Config.Delete()
			Utils.notify(
				ok and "Config Deleted" or "Nothing Deleted",
				ok and "The saved config file was removed." or "No saved config found, or delfile is unsupported.",
				3
			)
		end,
	})

	-- ===== Script =====
	Tab:Section({ Title = "Script" })
	Tab:Button({
		Title = "Unload Game Modules",
		Desc = "Saves your config, turns everything off, removes ESP/FOV and restores the camera",
		Callback = function()
			for _, connection in Valdya.Connections do
				pcall(function()
					connection:Disconnect()
				end)
			end
			table.clear(Valdya.Connections)
			pcall(function()
				Valdya.Window:Destroy()
			end)
		end,
	})
end

task.spawn(function()
	local start = os.clock()
	while not Valdya.Tabs.Settings and os.clock() - start < 10 do
		task.wait()
	end

	local Tab = Valdya.Tabs.Settings
	if not Tab then
		Tab = Valdya.Window:Tab({ Title = "Settings", Icon = "cog", ShowTabTitle = true })
		Valdya.Tabs.Settings = Tab
	end

	local ok, err = pcall(build, Tab)
	if not ok then
		warn("[MeuJogo] Settings: " .. tostring(err))
	end
end)
