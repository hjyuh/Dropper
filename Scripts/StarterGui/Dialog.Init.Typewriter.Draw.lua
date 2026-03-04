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
local shared = require(script:FindFirstAncestor("Typewriter").Shared)

local soundService = game:GetService("SoundService")
local userInputService = game:GetService("UserInputService")
local textService = game:GetService("TextService")
local runService = game:GetService("RunService")
local defaultFPSInterval = shared.defaultFPSInterval
local Spr = shared.Spr
local utf8sub = shared.utf8sub
local Tween = shared.Tween
local intervals = shared.intervals

type Letter = {
	letter: TextLabel,
	currentLetter: string,
	wrapper: TextLabel,
	passed: boolean,
	timePosition: number,
	targetFrame: Frame,
}

return function(textInfo, textSorter: Frame, baseFrame: Frame)
	local removeTime = textInfo.TimeAfter or 3.75
	local stopRequest = (if textInfo.StopRequest == nil then false else textInfo.StopRequest)
	local waitUntilFade = (if textInfo.WaitUntilFade == nil then true else textInfo.WaitUntilFade)

	local xBounds = baseFrame.AbsoluteSize.X
	local sorterClone = textSorter:Clone()
	local lines: { Frame } = { textSorter }

	local totalBounds = 0
	local totalLetters = 0
	for _, info in textInfo.Texts do
		local currentText = info.Text
		local currentInfo = info.Info or {}
		local interval = (currentInfo.Interval or defaultFPSInterval)
		local font = (currentInfo.Font or shared.template.FontFace)
		local isSkipped = false
		local canSkip = (if currentInfo.CanSkip == nil then true else currentInfo.CanSkip)
		local textColor = (currentInfo.TextColor or Color3.new(1, 1, 1))

		local currentIntervals = table.clone(intervals)
		if typeof(info.Intervals) == "table" then
			for letter, interval in info.Intervals do
				currentIntervals[letter] = interval
			end
		end

		local connections: { RBXScriptConnection } = {}
		local function skip()
			isSkipped = true
			for i, connection in connections do
				connection:Disconnect()
				connections[i] = nil
			end
		end

		table.insert(
			connections,
			userInputService.InputBegan:Connect(function(input: InputObject, gameProccessed: boolean)
				if gameProccessed or not canSkip then
					return
				end
				if
					(input.UserInputType ~= Enum.UserInputType.MouseButton1)
					and (input.UserInputType ~= Enum.UserInputType.Touch)
				then
					return
				end
				skip()
			end)
		)

		local params = Instance.new("GetTextBoundsParams")
		params.Font = font
		params.Size = currentInfo.TextSize or 30
		params.Width = 200

		local words = {}
		local wordSplit = currentText:split(" ")
		local totalTime = 0
		local localTotalLetters = 0
		for j, word in wordSplit do
			if j < #wordSplit then
				word ..= " "
			end

			local letters: { Letter } = {}
			local letterTimeOffset = 0
			for l = 1, utf8.len(word) :: number do
				local currentLetter = utf8sub(word, l, l)
				local letterWrapper = shared.template:Clone()
				local letter = letterWrapper:FindFirstChild("TextLabel")

				letter.TextSize = currentInfo.TextSize or 30
				letterWrapper.TextSize = currentInfo.TextSize or 30
				letter.FontFace = font
				letterWrapper.FontFace = font
				letter.TextColor3 = textColor
				letterWrapper.TextColor3 = textColor

				params.Text = currentLetter

				local bounds = textService:GetTextBoundsAsync(params)
				local letterBounds = math.ceil(bounds.X)

				letterWrapper.Name = `{j}-{l}_{currentLetter}`
				letterWrapper.Size = UDim2.fromOffset(letterBounds, 30)
				totalBounds += letterBounds

				if totalBounds >= xBounds then
					totalBounds = 0
					local newFrame = sorterClone:Clone()
					table.insert(lines, newFrame)

					for _, letterData in letters do
						letterData.wrapper.Parent = newFrame
						letterData.targetFrame = newFrame
					end
				end

				letter.Text = currentLetter
				letter.TextTransparency = 1
				letter.Position = UDim2.fromOffset(0, currentInfo.FromTop and -15 or 15)
				letterWrapper.Parent = lines[#lines]
				letters[l] = {
					letter = letter,
					currentLetter = currentLetter,
					wrapper = letterWrapper,
					passed = false,
					timePosition = letterTimeOffset,
					targetFrame = lines[#lines],
				}

				localTotalLetters += 1
				totalLetters += 1
				letterWrapper.LayoutOrder = totalLetters
				letterTimeOffset += (if interval > 0 then interval else 0) * (currentIntervals[currentLetter:lower()] or 1)

				local currentLetterID = localTotalLetters
				task.delay(interval * currentLetterID, function()
					local effects = info.Effects or {}
					for effectName, effectValue in effects do
						local effect = shared.TextEffects:FindFirstChild(effectName)
						if not effect then
							continue
						end

						local required = require(effect) :: any
						required(
							letter,
							textSorter,
							currentLetterID,
							table.unpack(typeof(effectValue) == "table" and effectValue or { effectValue })
						)
					end
				end)
			end

			local waitTime = currentInfo.WaitTime or interval
			if waitTime >= 0 then
				letterTimeOffset += waitTime
			end

			words[j] = {
				letters = letters,
				startTime = totalTime,
			}

			totalTime += letterTimeOffset
		end

		local startTime = os.clock()
		local continueYield = Instance.new("BindableEvent")
		local stepConnection
		stepConnection = runService.Heartbeat:Connect(function()
			local elapsedTime = (os.clock() - startTime)
			for _, word in words do
				if not ((elapsedTime >= word.startTime) or isSkipped) then
					continue
				end

				local currentElapsed = (elapsedTime - word.startTime)
				for _, labels in word.letters do
					if labels.passed then
						continue
					end
					if not ((currentElapsed >= labels.timePosition) or isSkipped) then
						continue
					end
					labels.passed = true
					if labels.targetFrame.Parent ~= baseFrame then
						labels.targetFrame.Parent = baseFrame
					end

					labels.wrapper.Visible = true
					Spr.target(labels.letter, currentInfo.Damping or 0.45, currentInfo.Frequency or 2.65, {
						TextTransparency = 0,
						Position = UDim2.new(),
					})

					if isSkipped then
						Spr.stop(labels.letter, "TextTransparency")
						Spr.stop(labels.letter, "Position")
						labels.letter.Position, labels.letter.TextTransparency = UDim2.new(), 0
					else
						if labels.currentLetter ~= "" and labels.currentLetter ~= " " then
							local typeSound = (info.TypeSound or shared.Type):Clone()
							local pitchRange = typeSound:GetAttribute("PitchRange") or NumberRange.new(97, 150)
							typeSound.Parent = soundService
							typeSound.PlaybackSpeed = (Random.new():NextInteger(pitchRange.Min, pitchRange.Max) / 100)

							soundService:PlayLocalSound(typeSound)
							task.delay(typeSound.TimeLength + 0.1, typeSound.Destroy, typeSound)
						end
					end
				end
			end

			if (elapsedTime >= totalTime) or isSkipped then
				stepConnection:Disconnect()
				stepConnection = nil :: any
				continueYield:Fire()
			end
		end)

		continueYield.Event:Wait()
		continueYield:Destroy()
	end

	local function clear()
		local clearInterval = textInfo.ClearInterval or defaultFPSInterval
		clearInterval = if clearInterval > 0 then clearInterval else 0

		for _, sorter in lines do
			local textChildren = sorter:GetChildren()
			local textStatuses = {}
			for i = 1, #textChildren do
				local holder = textChildren[i]
				local letter = holder:FindFirstChildWhichIsA("TextLabel")
				if not letter then
					continue
				end

				textStatuses[i] = {
					holder = holder,
					letter = letter,
					isClearing = false,
					cleared = false,
					timePosition = i * clearInterval,
				}
			end

			local startTime = os.clock()
			local continueYield = Instance.new("BindableEvent")
			local stepConnection
			stepConnection = runService.Heartbeat:Connect(function()
				local totalCleared = 1
				local elapsedTime = (os.clock() - startTime)
				for _, data in textStatuses do
					if data.cleared then
						totalCleared += 1
						continue
					end

					if data.isClearing then
						continue
					end
					if elapsedTime < data.timePosition then
						continue
					end

					local letter = data.letter
					task.spawn(function()
						data.isClearing = true
						Spr.stop(letter, "TextTransparency")
						Spr.stop(letter, "Position")
						Tween(true, letter, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
							TextTransparency = 1,
							TextStrokeTransparency = 1,
							Position = UDim2.fromOffset(0, 15),
						})

						data.cleared = true
					end)
				end

				if totalCleared >= #textStatuses then
					stepConnection:Disconnect()
					stepConnection = nil :: any
					continueYield:Fire()
				end
			end)

			continueYield.Event:Wait()
			continueYield:Destroy()
			sorter:Destroy()
		end
	end

	if not stopRequest then
		task.wait(removeTime)
		if waitUntilFade then
			clear()
		else
			task.spawn(clear)
		end
		return
	end

	return clear
end
