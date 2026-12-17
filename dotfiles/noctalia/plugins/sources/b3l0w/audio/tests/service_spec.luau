--!nonstrict
-- Spec del BACK del service (F8): los módulos puros que usa el service.
--   ./tests/run.sh service

local STUB = require("./stub")
local busy = require("./lib/service/busy")
local nonce = require("./lib/service/nonce")
local store = require("./lib/store")
local pactl = require("./lib/domain/pactl")
local normalize = require("./lib/domain/normalize")
local keys = require("./lib/keys")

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

-- ── B-05/B-07: el busy tiene dueño ─────────────────────────────────────

local S = { busy = false }
local token = busy.claim(S, 1000)
check(S.busy == true, "busy: claim toma el turno")
check(busy.release(S, token + 1) == false, "busy: un token ajeno no libera")
check(S.busy == true, "busy: sigue tomado tras un release ajeno")
check(busy.release(S, token) == true, "busy: el dueño libera")
check(S.busy == false, "busy: queda libre")
check(busy.stuck(S, 1000) == false, "busy: libre no está colgado")
S.busy = true
S.busySince = 1000
check(busy.stuck(S, 1000 + 29) == false, "busy: 29 s no es colgado")
check(busy.stuck(S, 1000 + 30) == true, "busy: 30 s es colgado")
busy.release(S)
check(S.busy == false and S.busySince == nil, "busy: el watchdog fuerza el release")

-- ── B-10: la ventana de nonces ─────────────────────────────────────────

local set = nonce.new()
check(nonce.check(set, "a") == false, "nonce: nuevo no es repetido")
check(nonce.check(set, "b") == false, "nonce: otro nuevo")
check(nonce.check(set, "a") == true, "nonce: A→B→A se rechaza")
check(nonce.check(set, "") == false, "nonce: vacío no deduplica")
for i = 1, nonce.LIMIT do
	nonce.check(set, "n" .. i)
end
check(set.seen["a"] == nil, "nonce: la ventana tira los viejos")
check(set.seen["n" .. nonce.LIMIT] == true, "nonce: el último sigue")
eq(nonce.unique(7, 1000), "ipc-1000-7", "nonce: el IPC genera uno único")

-- ── B-02/B-08: el store ────────────────────────────────────────────────

local path = STUB.dir .. "/snapshot.json"
STUB.files = {}
STUB.files[path] = "no es json"
eq(store.load("snapshot.json"), nil, "store: un JSON truncado devuelve nil (pcall)")
STUB.files[path] = '{"version":1}'
check(store.load("snapshot.json") ~= nil, "store: un JSON válido se lee")

STUB.files = {}
STUB.renamed = {}
check(store.save("snapshot.json", { version = 1, at = 5 }) == true, "store: guarda")
check(#STUB.renamed == 1 and STUB.renamed[1].to == path, "store: guarda con temp+rename (atómico)")
check(STUB.files[path .. ".tmp"] == nil, "store: no deja el temporal")

local migrated = store.migrate({ version = 1, sinks = { { name = "x" } }, at = 9 })
eq(migrated.version, 1, "store: migrate conserva la versión")
eq(#migrated.sinks, 1, "store: migrate conserva los sinks")
eq(migrated.at, 9, "store: migrate conserva la hora")
eq(#store.migrate("basura").sinks, 0, "store: migrate de basura devuelve el shape")

-- ── B-12: el label del perfil HFP ──────────────────────────────────────

eq(pactl.codec_label("headset-head-unit"), "HFP", "HFP sin sufijo no se etiqueta CVSD")
eq(pactl.codec_label("headset-head-unit-cvsd"), "CVSD", "HFP CVSD se etiqueta CVSD")
eq(pactl.codec_label("headset-head-unit-msbc"), "mSBC", "HFP mSBC se etiqueta mSBC")

-- ── B-04: los espacios de ids separados ────────────────────────────────

local cards = {
	{ id = 65, objectId = 40, serial = 500, name = "A" },
	{ id = 40, objectId = 41, serial = 501, name = "B" },
}
local maps = normalize.cardMaps(cards)
eq(maps.index[65].name, "A", "cardMaps: index 65 es A")
eq(maps.object[40].name, "A", "cardMaps: object 40 es A")
eq(maps.index[40].name, "B", "cardMaps: index 40 es B (no lo pisa el object de A)")
eq(normalize.resolveCard(maps, 40).name, "A", "resolve: el object.id manda sobre el índice")
eq(normalize.resolveCard(maps, 40, true).name, "B", "resolve: canonical usa el índice")
eq(normalize.resolveCard(maps, 500).name, "A", "resolve: el serial como respaldo")

-- ── B-15: decorate limpia la batería/códec viejos ──────────────────────

local row = { name = "sink1", address = "", battery = 80, codec = "sbc", codecRaw = "sbc" }
normalize.decorate({ row }, {}, "sink", { battery = {}, nodeCodecs = {} })
check(row.battery == nil, "decorate: la batería vieja se limpia")
check(row.codec == nil, "decorate: el códec viejo se limpia")

-- ── B-11: el contrato de acciones ──────────────────────────────────────

check(keys.isAction("refresh") == true, "keys: refresh es una acción")
check(keys.isAction("inventada") == false, "keys: una inventada no")

print(("%d ok, %d fallos"):format(passed, failed))
if failed > 0 then
	error("faltan checks")
end
