local UiSession = {
	started = false,
	modal = nil,
	effects = true,
	music = true,
	planetLoading = false,
	sensitivity = 1,
}
local changed = Instance.new("BindableEvent")
UiSession.Changed = changed.Event

function UiSession.start()
	UiSession.started = true
	changed:Fire()
end

function UiSession.show(name)
	UiSession.modal = name
	changed:Fire()
end

function UiSession.toggle(name)
	if UiSession.modal == name then
		UiSession.show(nil)
	else
		UiSession.show(name)
	end
end

function UiSession.set(key, value)
	if UiSession[key] ~= value then
		UiSession[key] = value
		changed:Fire()
	end
end

return UiSession
