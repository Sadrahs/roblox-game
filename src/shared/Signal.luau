--!strict
-- Minimal signal: connect callbacks, fire them in their own threads.

export type Signal<T...> = {
	connect: (self: Signal<T...>, callback: (T...) -> ()) -> (),
	fire: (self: Signal<T...>, T...) -> (),
}

local Signal = {}

function Signal.new<T...>(): Signal<T...>
	local callbacks: { (T...) -> () } = {}
	local signal = {}

	function signal.connect(_self: Signal<T...>, callback: (T...) -> ())
		table.insert(callbacks, callback)
	end

	function signal.fire(_self: Signal<T...>, ...: T...)
		for _, callback in callbacks do
			task.spawn(callback, ...)
		end
	end

	return signal :: any
end

return Signal
