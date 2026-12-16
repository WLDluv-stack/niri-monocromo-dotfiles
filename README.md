# niri-monocromo-dotfiles

Escritorio monocromo con [Niri](https://github.com/YaLTeR/niri) para Arch Linux y derivados. Una sola paleta en todo: fondo `#2C2C29`, texto `#F8FAE5`, grises `#B8BAB0` y `#787A72`, acento oliva-gris `#8C8A70` y bordes rectos.

![Escritorio niri monocromo con fastfetch y yazi](assets/screenshot.png)

![Demo del escritorio con cava animado](assets/demo.gif)

## Qué incluye

| Módulo | Qué es | Destino |
|---|---|---|
| `niri` | Compositor (config.kdl: binds, layout latam, focus-ring monocromo) | `~/.config/niri/` |
| `waybar` | Barra con workspaces de niri, cava, clima, portapapeles y luz nocturna | `~/.config/waybar/` |
| `fuzzel` | Lanzador de aplicaciones | `~/.config/fuzzel/` |
| `kitty` | Terminal con paleta monocroma | `~/.config/kitty/` |
| `swaylock` | Bloqueo de pantalla | `~/.config/swaylock/` |
| `swaync` | Notificaciones | `~/.config/swaync/` |
| `gtk` | Tema GTK 3 y 4 monocromo, Papirus-Dark, capitaine-cursors | `~/.config/gtk-3.0/` y `~/.config/gtk-4.0/` |
| `btop` | Monitor con tema monocromo | `~/.config/btop/` |
| `fastfetch` | Info del sistema | `~/.config/fastfetch/` |
| `yazi` | Gestor de archivos en terminal | `~/.config/yazi/` |
| `zathura` | Visor de PDF | `~/.config/zathura/` |
| `nano` | Editor | `~/.nanorc` |
| `zsh` | Shell con Oh My Zsh y Powerlevel10k monocromo | `~/.zshrc`, `~/.p10k.zsh`, `~/.oh-my-zsh/custom/` |
| `fonts` | Fuentes 0xProto Nerd Font | `~/.local/share/fonts/` |
| `bash` | Shell Bash (`.bashrc`, `.profile`, `.bash_logout`) | `~/` |
| `nvim` | Neovim con LazyVim | `~/.config/nvim/` |
| `base` | konsolerc y opencode | `~/.config/` |
| `system` | Tema GTK del sistema y greeter de LightDM (con sudo, solo si se pide) | `/usr/share/themes/` y `/etc/lightdm/` |

## Requisitos

- Arch Linux o un derivado (Manjaro, EndeavourOS, Garuda, CachyOS…). El instalador solo soporta Arch por el momento.
- `git` para clonar el repo.

## Instalación

```bash
git clone https://github.com/WLDluv-stack/niri-monocromo-dotfiles.git
cd niri-monocromo-dotfiles
bash install.sh
```

Sin argumentos pregunta si quieres **Todo** (paquetes + enlaces) o **Solo el tema** (solo enlaces). También se puede elegir sin preguntar:

```bash
bash install.sh --todo       # paquetes + enlaces
bash install.sh --solo-tema  # solo enlaces, sin paquetes
bash install.sh --dry-run    # muestra qué haría, sin tocar nada
```

O instalar módulos sueltos, sin paquetes:

```bash
bash install.sh niri waybar fuzzel
bash install.sh kitty zsh
```

Los archivos que ya existan se respaldan antes de enlazar en `~/.local/share/dotfiles-backup/<fecha-hora>/`. El instalador solo usa `sudo` si falta algún paquete; si ya está todo instalado, no pide contraseña.

## Atajos de teclado

`Mod` es la tecla Super.

### Aplicaciones

| Atajo | Acción |
|---|---|
| `Mod + Enter` | Abrir kitty |
| `Mod + D` | Abrir fuzzel (lanzador de aplicaciones) |
| `Mod + W` | Abrir waypaper (fondos de pantalla) |
| `Mod + Shift + V` | Historial del portapapeles con cliphist y fuzzel |

### Ventanas y columnas

| Atajo | Acción |
|---|---|
| `Mod + Q` | Cerrar la ventana |
| `Mod + F` | Maximizar la columna |
| `Mod + Shift + F` | Pantalla completa |
| `Mod + V` | Alternar ventana flotante |
| `Mod + R` | Cambiar entre anchos predefinidos de columna |
| `Mod + C` | Centrar la columna |
| `Mod + -` | Reducir el ancho de la columna 10% |
| `Mod + =` | Aumentar el ancho de la columna 10% |
| `Mod + Shift + -` | Reducir el alto de la ventana 10% |
| `Mod + Shift + =` | Aumentar el alto de la ventana 10% |
| `Mod + ←` | Enfocar la columna de la izquierda |
| `Mod + →` | Enfocar la columna de la derecha |
| `Mod + ↓` | Enfocar la ventana de abajo |
| `Mod + ↑` | Enfocar la ventana de arriba |
| `Mod + H` | Enfocar la columna de la izquierda |
| `Mod + L` | Enfocar la columna de la derecha |
| `Mod + J` | Enfocar la ventana de abajo |
| `Mod + K` | Enfocar la ventana de arriba |
| `Mod + Shift + ←` | Mover la columna a la izquierda |
| `Mod + Shift + →` | Mover la columna a la derecha |
| `Mod + Shift + ↓` | Mover la ventana hacia abajo |
| `Mod + Shift + ↑` | Mover la ventana hacia arriba |
| `Mod + Shift + H` | Mover la columna a la izquierda |
| `Mod + Shift + L` | Mover la columna a la derecha |
| `Mod + Shift + J` | Mover la ventana hacia abajo |
| `Mod + Shift + K` | Mover la ventana hacia arriba |

### Workspaces

| Atajo | Acción |
|---|---|
| `Mod + 1` | Ir al workspace 1 |
| `Mod + 2` | Ir al workspace 2 |
| `Mod + 3` | Ir al workspace 3 |
| `Mod + 4` | Ir al workspace 4 |
| `Mod + Shift + 1` | Mover la columna al workspace 1 |
| `Mod + Shift + 2` | Mover la columna al workspace 2 |
| `Mod + Shift + 3` | Mover la columna al workspace 3 |
| `Mod + Shift + 4` | Mover la columna al workspace 4 |
| `Mod + Tab` | Vista general (overview) |

### Sistema y media

| Atajo | Acción |
|---|---|
| `Mod + Shift + X` | Bloquear la pantalla con swaylock |
| `Subir volumen` | Subir el volumen 5% |
| `Bajar volumen` | Bajar el volumen 5% |
| `Silencio` | Silenciar o reactivar el audio |
| `Subir brillo` | Subir el brillo 5% |
| `Bajar brillo` | Bajar el brillo 5% |
| `Mod + Shift + E` | Salir de Niri |

### Capturas

| Atajo | Acción |
|---|---|
| `Print` | Capturar una zona |
| `Ctrl + Print` | Capturar la pantalla completa |
| `Alt + Print` | Capturar la ventana enfocada |

## Paquetes

En modo Todo instala con pacman solo los que falten: niri, xwayland-satellite, waybar, fuzzel, kitty, swaync, swaylock, swayidle, wlsunset, wl-clipboard, cliphist, brightnessctl, wireplumber, pavucontrol, blueman, network-manager-applet, cava, yazi, zathura, zathura-pdf-mupdf, nano, papirus-icon-theme, capitaine-cursors, ttf-jetbrains-mono-nerd, polkit-gnome, xdg-desktop-portal-gnome, gum, zsh, git, curl, btop, fastfetch y neovim.

Opcional desde AUR: **waypaper** (gestor de fondos; la config de niri lo lanza al inicio con `waypaper --restore`). Instálalo con tu helper de AUR favorito, por ejemplo `yay -S waypaper`.

El instalador no activa servicios. Si los necesitas, actívalos tú:

```bash
sudo systemctl enable --now NetworkManager bluetooth
sudo systemctl enable lightdm   # si usas LightDM como gestor de sesión
```

El módulo `system` (tema GTK en `/usr/share/themes` y configuración del greeter de LightDM en `/etc/lightdm`) nunca se instala por defecto; pídelo explícitamente con `bash install.sh system`.

## Desinstalación

```bash
bash uninstall.sh
```

Quita los enlaces del repo y restaura el respaldo más reciente. No desinstala paquetes ni toca el módulo `system`.

## Licencia

[GPL-3.0](LICENSE)
