---Show a debug message
---@param message any
return function(message)
	hl.notification.create({
		text = tostring(message),
		timeout = 3000, -- milliseconds
	})
end
