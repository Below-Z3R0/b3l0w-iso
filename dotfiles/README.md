# Dotfiles del perfil desktop

Lo que `b3l0w install system --profile=desktop --dotfiles .` copia al home.
Se aplican **con backup**: si el destino existe, queda como `<destino>.bak-<fecha>`.

## Qué hay

| Carpeta | Destino | Qué es |
|---|---|---|
| `fish/` | `~/.config/fish` | `config.fish` (prompt, aliases, greeting) y `functions/` (`ver`, `vy`, `vn`) |
| `yazi/` | `~/.config/yazi` | `yazi.toml` (openers), `keymap.toml` y `theme.toml` |
| `fastfetch/` | `~/.config/fastfetch` | las tres configs del greeting (completa, min, micro) |
| `noctalia/` | `~/.config/noctalia` | `config.toml` (base), `settings.toml` (overrides de la UI), `templates/`, `plugins/materialized/` (plugins habilitados), `plugins/sources/{official,community,b3l0w}/` (fuentes `kind = "path"` de plugins, para que se descubran sin red), `wallpapers/` |
| `umbriel/` | `~/.config/umbriel` | `config.toml` (keybinds) + `noctalia.toml` |
| `kitty/` | `~/.config/kitty` | `kitty.conf` + `themes/noctalia.conf` y `noctalia-dark.conf` |

## Qué NO se versiona a propósito

- `fish_variables` (estado universal: puede tener tokens y credenciales).
- `fish/completions/` (los generan bun, copilot, etc.).
- Los `*.bak-*`.
- El binario de `kitty-shapes` (172 MB) y el de `boot-preview`: los instala `b3l0w install`.
- `fastfetch/emblem/` (salida en runtime del greeting).
- El script `b3l0wz3r0-fastfetch`: lo instala `kitty-shapes install`.

## Noctalia: config vs state (y secretos)

`~/.config/noctalia/config.toml` son los **defaults**. La UI del shell (Settings)
no escribe ahí: guarda lo que cambiás en `~/.local/state/noctalia/settings.toml`,
que **pisa** al config. Por eso el archivo puede decir una cosa y la UI otra.

Se versionan los dos (`config.toml` y `settings.toml`), los plugins ya
materializados (`plugins/materialized/`, lo que Noctalia exporta al habilitarlos),
las fuentes de plugins (`plugins/sources/{official,community,b3l0w}/`) y el
wallpaper. Las fuentes van como `kind = "path"` en `settings.toml` (apuntan a
`~/.config/noctalia/plugins/sources/<nombre>`): así el shell descubre los plugins
sin clonar nada de GitHub y la ISO funciona 100% offline. Las fuentes git no
sirven offline (el clon se descarga al arrancar) y un clon sin `.git` se rechaza.
El plugin `b3l0w/settings` (fuente dev `plugins-dev`, path a un worktree local)
no va en la ISO: no está en `enabled`.

`b3l0w-user-config` (en la ISO: `/usr/local/bin/b3l0w-user-config`) los copia al
home, manda `settings.toml` + `plugins/materialized/` a
`~/.local/state/noctalia/` y reemplaza `/home/b3low-z3r0` por el home real en los
TOML. Lo usan `customize_airootfs.sh` (liveuser) y `shellprocess@b3l0w` (instalado).

Para regenerar el config base:

```bash
noctalia config export > dotfiles/noctalia/config.toml
```

Antes de commitear, **redactar credenciales**: el export puede traer
`[plugin_settings."…"] client_secret = "…"`. Se deja vacío y cada máquina lo
configura desde la UI. Nunca commitear el valor.

## Rutas

Las rutas absolutas del autor se reemplazan por `$HOME` donde el programa lo
expande (fish, keybinds de Umbriel) o, en los TOML de Noctalia, por sed al
desplegar (`b3l0w-user-config`).
