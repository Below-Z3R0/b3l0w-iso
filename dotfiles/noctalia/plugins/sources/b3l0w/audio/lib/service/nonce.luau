--!strict
-- Ventana acotada de nonces vistos.
--
-- El dedup de una sola ranura (el último nonce) dejaba pasar la secuencia
-- A → B → A: el mismo nonce se ejecutaba dos veces. Acá hay un set con
-- ventana: se recuerdan los últimos LIMIT nonces.
--
-- Es lógica pura: se prueba sin host.

local M = {}

-- Cuántos nonces se recuerdan (los más viejos se caen).
M.LIMIT = 32

function M.new(): any
	return { seen = {}, order = {} }
end

-- Registra el nonce. Devuelve true si YA se había visto (pedido repetido).
function M.check(set: any, value: any): boolean
	local nonce = tostring(value or "")
	if nonce == "" then
		return false
	end
	if set.seen[nonce] == true then
		return true
	end
	set.seen[nonce] = true
	table.insert(set.order, nonce)
	while #set.order > M.LIMIT do
		local old = table.remove(set.order, 1)
		set.seen[old] = nil
	end
	return false
end

-- Nonce único para el camino IPC: el host no manda nonce por ahí.
function M.unique(seq: number, stamp: number): string
	return "ipc-" .. tostring(stamp) .. "-" .. tostring(seq)
end

return M
