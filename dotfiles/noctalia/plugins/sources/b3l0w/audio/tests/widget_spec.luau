--!nonstrict
-- Specs del WIDGET de barra de b3l0w/audio: el texto de la barra y el
-- tooltip.
--
-- El widget es un entry (define globales), así que el runner lo copia con
-- un stub de host y le devuelve un módulo con `paint` para poder forzarla.
--
--   ./tests/run.sh widget

local STUB = require("./lib/stub")

-- El estado que publica el service: una salida por defecto con volumen y
-- batería. El widget lo cachea al cargar, así que va antes del require.
STUB.stateValue = {
	sinks = {
		{ name = "sink1", description = "Salida", volume = 42, battery = 77, active = true, muted = false },
	},
	sources = {},
	defaultSinkName = "sink1",
	allMuted = false,
}

local widget = require("./widget")

local passed, failed = 0, 0

local function check(ok, label, detail)
	if ok then
		passed += 1
		print("ok   " .. label)
	else
		failed += 1
		local extra = ""
		if detail ~= nil then
			extra = "  -> " .. tostring(detail)
		end
		print("FAIL " .. label .. extra)
	end
end

local function eq(real, esperado, label)
	check(real == esperado, label, real)
end

-- ── 1. El texto de la barra ────────────────────────────────────────────
--
-- Con `show_percentage` solo (y `show_label` apagado) el texto tiene que
-- salir: antes exigía los dos y el setting era inerte (F7-07).

STUB.config.show_label = false
STUB.config.show_percentage = true
widget.paint()
eq(STUB.widgetText, "42%", "show_percentage solo muestra el porcentaje")

STUB.config.show_percentage = false
widget.paint()
eq(STUB.widgetText, "", "sin los dos settings no hay texto en la barra")

STUB.config.show_label = true
widget.paint()
eq(STUB.widgetText, "42%", "show_label solo también muestra el porcentaje")

-- ── 2. El tooltip respeta `show_battery` ──────────────────────────────
--
-- La card del panel respeta el setting; el tooltip lo ignoraba (F7-08).

local function tieneBateria(): boolean
	for _, row in ipairs(STUB.widgetTooltip or {}) do
		if row.key == "widget.battery" then
			return true
		end
	end
	return false
end

STUB.config.show_battery = false
widget.paint()
check(not tieneBateria(), "el tooltip no muestra la batería con show_battery apagado")

STUB.config.show_battery = true
widget.paint()
check(tieneBateria(), "el tooltip muestra la batería con show_battery prendido")

-- ── 3. El resto del tooltip ───────────────────────────────────────────
STUB.widgetTooltip = {}
widget.paint()
local claves: { string } = {}
for _, row in ipairs(STUB.widgetTooltip or {}) do
	table.insert(claves, tostring(row.key))
end
check(#claves >= 3, "el tooltip trae salida, entrada y pista", table.concat(claves, ", "))

print(("%d ok, %d fallos"):format(passed, failed))
if failed > 0 then
	error("faltan checks")
end
