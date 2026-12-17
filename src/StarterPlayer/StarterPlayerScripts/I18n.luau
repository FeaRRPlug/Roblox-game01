local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local locales = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("LocaleData"))
local languageRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LanguageRequest")

local I18n = {}
local changed = Instance.new("BindableEvent")
local platformCode = string.lower(LocalizationService.RobloxLocaleId)
local language = player:GetAttribute("InterfaceLanguage") or (if platformCode:sub(1,2) == "ru" then "ru" else "en")
local manual = false
I18n.Changed = changed.Event

local function apply(code)
	if language ~= code then
		language = code
		changed:Fire()
	end
end

function I18n.code()
	return language
end

function I18n.set(code)
	if code ~= "ru" and code ~= "en" then
		return
	end
	manual = true
	apply(code)
end

function I18n.save()
	manual = true
	languageRemote:FireServer(language)
end

function I18n.t(key, ...)
	local phrases = locales[key]
	if not phrases then
		return key
	end
	local phrase = phrases[if language == "ru" then 1 else 2]
	if select("#", ...) > 0 then
		return string.format(phrase, ...)
	end
	return phrase
end

player:GetAttributeChangedSignal("InterfaceLanguage"):Connect(function()
	local code = player:GetAttribute("InterfaceLanguage")
	if not manual and (code == "ru" or code == "en") then
		apply(code)
	end
end)
return I18n
