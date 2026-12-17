--!strict
-- El dueño del `busy` y el reloj de la vuelta.
--
-- El `busy` tiene dueño (un token): una vuelta superada o una acción vieja
-- NO pueden limpiar el `busy` de la vuelta que está corriendo. Sin eso el
-- tick abre una tercera vuelta en paralelo con la que sigue.
--
-- Es lógica pura sobre la tabla `S` del service: se prueba sin host.

local M = {}

-- Cuánto puede tardar una vuelta antes de que el watchdog la dé por colgada.
M.STUCK_SECONDS = 30

-- Toma el turno y devuelve el token del dueño.
function M.claim(S: any, now: number): number
	S.turn = (tonumber(S.turn) or 0) + 1
	S.busyToken = S.turn
	S.busy = true
	S.busySince = now
	return S.turn
end

-- Suelta el turno. Con token: sólo si es el dueño. Sin token: fuerza (lo
-- usa el watchdog). Devuelve true si el turno quedó libre.
function M.release(S: any, token: number?): boolean
	if token ~= nil and S.busyToken ~= token then
		return false
	end
	S.busy = false
	S.busyToken = nil
	S.busySince = nil
	return true
end

-- ¿La vuelta está colgada? El service `busy` hace más de STUCK_SECONDS.
function M.stuck(S: any, now: number): boolean
	if not S.busy then
		return false
	end
	if S.busySince == nil then
		return false
	end
	return (now - S.busySince) >= M.STUCK_SECONDS
end

return M
