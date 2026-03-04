--!strict
--[[
--------------------------------------------------------------------------------
-=-=-=-=-=-=-=-=-=-=-=-=-=-=-=
⚠️  WARNING - PLEASE READ! ⚠️
=-=-=-=-=-=-=-=-=-=-=-=-=-=-=-

If you are submitting to EToH:
PLEASE, **DO NOT** make any script edits to this script.
This is a core script and any edits you make to this script will NOT work
elsewhere.

If you have any suggestions, please let us know.
Thank you
--------------------------------------------------------------------------------
]]
local tweenService: TweenService = game:GetService("TweenService")

return {
	template = script.template,
	TextEffects = script.Parent.TextEffects,
	Type = script.Type,
	Spr = require(script.Spr),

	defaultFPSInterval = (1 / 50),
	BASE_VIEWPORT_X = 1240,
	intervals = {
		[","] = 10,
		[";"] = 10,
		[":"] = 10,
		["."] = 20,
		["!"] = 20,
		["?"] = 20,
	},

	utf8sub = function(s: string, i: number, j: number): string
		return string.sub(s, utf8.offset(s, i), utf8.offset(s, j + 1) - 1)
	end,

	Tween = function(await: boolean, ...): Tween
		local tween: Tween = tweenService:Create(...)
		local function startPlay()
			tween:Play()
			tween.Completed:Wait()
			tween:Destroy()
		end

		if await then
			startPlay()
		else
			task.spawn(startPlay)
		end

		return tween
	end,
}
