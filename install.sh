#!/usr/bin/env bash
#
# install.sh — Dotfiles de niri (monocromo) para Arch Linux y derivadas.
# Uso:  bash install.sh                 (pregunta: todo o solo el tema)
#       bash install.sh --todo          (paquetes con pacman + enlaces)
#       bash install.sh --solo-tema     (solo enlaces, sin paquetes)
#       bash install.sh kitty waybar    (solo esos módulos, sin paquetes)
#       bash install.sh --todo zsh      (paquetes + solo el módulo zsh)
#       bash install.sh system          (tema GTK y LightDM en el sistema)
#       bash install.sh --dry-run       (solo muestra lo que haría; --dry vale)
#       bash install.sh --sin-paquetes  (no instala paquetes del sistema)
#       bash install.sh --help          (ayuda y lista de módulos)
#
# Solo funciona en Arch y derivadas (ID=arch o ID_LIKE con arch en
# /etc/os-release; la ruta se puede cambiar con OS_RELEASE_FILE, pensado
# para tests). Los enlaces se crean archivo por archivo, sin stow, con
# respaldo con fecha en ~/.local/share/dotfiles-backup/ de lo que ya
# exista. Los paquetes solo se instalan si faltan: si ya están todos, no
# se usa sudo ni se actualiza el sistema. No se activa ningún servicio.
# El módulo system (tema GTK en /usr/share/themes y la config de LightDM
# en /etc/lightdm) solo se instala si se pide explícitamente.
#
# Si gum está instalado y hay terminal de verdad, se usa para el banner,
# el menú de modo, la confirmación de chsh y los spinners. Sin gum (o sin
# terminal, o con NO_COLOR, o en --dry-run para menú/spinners) todo se ve
# y funciona como siempre, sin avisos por no tenerlo.
#
set -euo pipefail

# --- Salida bonita ----------------------------------------------------------
# Tema: secciones con "::" en cian y título en negrita, "✓" verde para lo
# que salió bien, "!" amarillo con texto atenuado para avisos, notas
# atenuadas y "✗" rojo para errores. Colores solo si la salida es una
# terminal (o FORCE_COLOR=1); con NO_COLOR o salida redirigida, todo sale
# en texto plano, pero los marcadores ::, ✓ y ! se imprimen igual.
if { [[ -t 1 ]] || [[ "${FORCE_COLOR:-}" == "1" ]]; } && [[ -z "${NO_COLOR:-}" ]]; then
    C_RESET='\033[0m'
    C_BOLD='\033[1m'
    C_DIM='\033[2m'
    C_GREEN='\033[32m'
    C_YELLOW='\033[33m'
    C_RED='\033[31m'
    C_CYAN='\033[36m'
else
    C_RESET='' C_BOLD='' C_DIM='' C_GREEN='' C_YELLOW='' C_RED='' C_CYAN=''
fi

# Encabezado de cada fase de la instalación: "::" en cian y título en negrita.
info() { printf '%b::%b %b%s%b\n' "$C_CYAN" "$C_RESET" "$C_BOLD" "$1" "$C_RESET"; }
# Algo que salió bien.
ok()   { printf '  %b✓%b %s\n' "$C_GREEN" "$C_RESET" "$1"; }
# Información secundaria, atenuada.
note() { printf '  %b%s%b\n' "$C_DIM" "$1" "$C_RESET"; }
# Aviso: sigue, pero ojo.
warn() { printf '  %b!%b %b%s%b\n' "$C_YELLOW" "$C_RESET" "$C_DIM" "$1" "$C_RESET"; }
# Error: se detiene aquí.
die()  { printf '  %b✗%b %s\n' "$C_RED" "$C_RESET" "$1" >&2; exit 1; }
err()  { printf '  %b✗%b %s\n' "$C_RED" "$C_RESET" "$1" >&2; }

# gum es opcional y solo se usa con terminal de verdad (las banderas se
# calculan tras leer los argumentos): GUM_BANNER para el banner (gum en
# PATH, stdout en terminal y sin NO_COLOR; vale también en --dry-run) y
# USE_GUM para menús y spinners (además stdin en terminal y no --dry-run).
GUM_BANNER=0
USE_GUM=0

# Banner limpio: caja redondeada con el título. Con gum la dibuja
# gum style; sin gum, la misma caja a mano (borde en cian, título en
# negrita; en texto plano si no hay colores). clear solo en terminal y
# nunca en --dry-run; con --help ni se llega aquí.
banner() {
    local titulo="Dotfiles de niri"
    if [[ -t 1 && "$DRY_RUN" -eq 0 ]]; then
        clear 2>/dev/null || true
    fi
    if [[ "$GUM_BANNER" -eq 1 ]] && gum style --border rounded --border-foreground 6 --padding "0 2" --bold "$titulo"; then
        echo
        return
    fi
    local linea="" i
    for ((i = 0; i < ${#titulo} + 4; i++)); do linea+="─"; done
    printf '%b╭%s╮%b\n' "$C_CYAN" "$linea" "$C_RESET"
    printf '%b│%b  %b%s%b  %b│%b\n' \
        "$C_CYAN" "$C_RESET" "$C_BOLD" "$titulo" "$C_RESET" "$C_CYAN" "$C_RESET"
    printf '%b╰%s╯%b\n' "$C_CYAN" "$linea" "$C_RESET"
    echo
}

# Corre un comando largo con spinner de gum si aplica; si no, directo.
# $1 es el título del spinner y el resto, el comando. Si el comando va
# con sudo, primero se cachean las credenciales con sudo -v (el prompt
# de contraseña quedaría oculto tras el spinner); si eso falla, el
# comando corre sin spinner para que el error se vea. gum spin propaga
# el código de salida, así el manejo de fallos es el mismo que sin spinner.
spin() {
    local titulo="$1"
    shift
    if [[ "$USE_GUM" -eq 0 ]]; then
        "$@"
        return
    fi
    if [[ -n "${SUDO:-}" && "$1" == "$SUDO" ]] && ! "$SUDO" -v; then
        "$@"
        return
    fi
    gum spin --spinner dot --spinner.foreground 6 --title "$titulo" --show-output -- "$@"
}

# Nota que se calla cuando el spinner de gum ya anuncia lo mismo.
spin_note() {
    if [[ "$USE_GUM" -eq 0 ]]; then
        note "$1"
    fi
}

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS_RELEASE_FILE="${OS_RELEASE_FILE:-/etc/os-release}"
MODULOS_VALIDOS="niri waybar fuzzel kitty swaylock swaync gtk btop fastfetch yazi zathura nano zsh fonts base system"

# Paquetes de los repos oficiales de Arch (verificados en
# archlinux.org/packages): swaync y capitaine-cursors están en extra, y
# zathura necesita un backend PDF aparte (zathura-pdf-mupdf). waypaper
# solo está en AUR, así que no va aquí: se avisa al final como opcional.
PACKAGES="niri xwayland-satellite waybar fuzzel kitty swaync swaylock swayidle wlsunset wl-clipboard cliphist brightnessctl wireplumber pavucontrol blueman network-manager-applet cava yazi zathura zathura-pdf-mupdf nano papirus-icon-theme capitaine-cursors ttf-jetbrains-mono-nerd polkit-gnome xdg-desktop-portal-gnome gum zsh git curl btop fastfetch neovim"
AUR_OPCIONALES="waypaper"

usage() {
    cat <<'EOF'
Uso: bash install.sh [opciones] [módulos...]

Solo Arch Linux y derivadas. Sin módulos, pregunta si instalar todo
(paquetes + tema) o solo el tema. Con módulos, enlaza solo los dotfiles
de esos módulos (con respaldo de lo que ya exista) y no instala
paquetes, salvo que también se pase --todo.

Opciones:
  --todo          Instala también los paquetes con pacman (solo los
                  que falten; si ya están todos, no se usa sudo).
  --solo-tema     Solo dotfiles, sin paquetes (con módulos equivale a
                  pasar solo los módulos).
  --sin-paquetes  No instala paquetes del sistema.
  --dry-run       Muestra qué se haría, sin tocar nada (--dry también vale).
  -h, --help      Muestra esta ayuda.

Módulos:
  niri      .config/niri
  waybar    .config/waybar
  fuzzel    .config/fuzzel
  kitty     .config/kitty
  swaylock  .config/swaylock
  swaync    .config/swaync
  gtk       .config/gtk-3.0 y .config/gtk-4.0
  btop      .config/btop
  fastfetch .config/fastfetch
  yazi      .config/yazi
  zathura   .config/zathura
  nano      .nanorc
  zsh       .zshrc, .p10k.zsh, .p10k-monocromo.zsh, .oh-my-zsh/custom
            (+ Oh My Zsh si falta y la pregunta de chsh)
  fonts     .local/share/fonts (+ fc-cache)
  base      bash/ (.bashrc, .bash_logout), fonts/.fonts.conf,
            base/.config (konsolerc, opencode), nvim/.config/nvim
            y nvim-lazy (-> ~/.local/share/nvim/lazy)
  system    Tema GTK en /usr/share/themes y lightdm-gtk-greeter.conf
            en /etc/lightdm (con sudo; solo si se pide explícitamente,
            nunca en la instalación completa)

Ejemplos:
  bash install.sh               # pregunta: todo o solo el tema
  bash install.sh --todo        # todo, sin preguntar
  bash install.sh niri waybar   # solo esos módulos
  bash install.sh --todo zsh    # paquetes + solo el módulo zsh
  bash install.sh system        # solo el tema del sistema
EOF
}

# --- Argumentos -------------------------------------------------------------
# La ayuda y los errores de módulo/opción responden antes de la
# restricción de Arch: se pueden consultar desde cualquier distro.
MODE=""
DRY_RUN=0
SIN_PAQUETES=0
MODULES=()
for arg in "$@"; do
    case "$arg" in
        --dry|--dry-run) DRY_RUN=1 ;;
        --sin-paquetes) SIN_PAQUETES=1 ;;
        --todo) MODE=todo ;;
        --solo-tema) MODE=tema ;;
        -h|--help) usage; exit 0 ;;
        -*)
            err "Opción desconocida: $arg"
            note "Módulos válidos: $MODULOS_VALIDOS" >&2
            usage >&2
            exit 1
            ;;
        *)
            case " $MODULOS_VALIDOS " in
                *" $arg "*)
                    ya=0
                    for m in "${MODULES[@]+"${MODULES[@]}"}"; do
                        [[ "$m" == "$arg" ]] && ya=1
                    done
                    [[ "$ya" -eq 0 ]] && MODULES+=("$arg")
                    ;;
                *)
                    err "Módulo desconocido: $arg"
                    note "Módulos válidos: $MODULOS_VALIDOS" >&2
                    exit 1
                    ;;
            esac
            ;;
    esac
done

# ¿Se puede usar gum? El banner solo pide gum en PATH, stdout en terminal
# y sin NO_COLOR (vale también en --dry-run). El menú y los spinners
# piden además stdin en terminal y que no sea --dry-run.
if [[ -z "${NO_COLOR:-}" && -t 1 ]] && command -v gum >/dev/null 2>&1; then
    GUM_BANNER=1
    if [[ "$DRY_RUN" -eq 0 && -t 0 ]]; then
        USE_GUM=1
    fi
fi

# ¿Se pidió el módulo $1? Sin módulos en la línea de comandos vale todo
# menos system, que solo entra si se pide explícitamente.
want() {
    if [[ "${#MODULES[@]}" -eq 0 ]]; then
        [[ "$1" != "system" ]]
        return
    fi
    local m
    for m in "${MODULES[@]}"; do
        [[ "$m" == "$1" ]] && return 0
    done
    return 1
}

banner
if [[ "$DRY_RUN" -eq 1 ]]; then
    warn "Modo de prueba: no se hará ningún cambio."
fi

# --- Solo Arch --------------------------------------------------------------
# Arch o derivada: ID=arch, o ID_LIKE con la palabra arch (Manjaro,
# EndeavourOS, Garuda, CachyOS...). Si no, error y salida sin tocar nada.
os_release_val() {
    local linea=""
    if [[ -f "$OS_RELEASE_FILE" ]]; then
        linea="$(grep -m1 "^$1=" "$OS_RELEASE_FILE" 2>/dev/null || true)"
    fi
    linea="${linea#*=}"
    linea="${linea%\"}"
    linea="${linea#\"}"
    linea="${linea%\'}"
    linea="${linea#\'}"
    printf '%s' "$linea"
}
OS_ID="$(os_release_val ID)"
OS_ID_LIKE="$(os_release_val ID_LIKE)"
es_arch=0
if [[ "$OS_ID" == "arch" ]]; then
    es_arch=1
else
    for palabra in $OS_ID_LIKE; do
        [[ "$palabra" == "arch" ]] && es_arch=1
    done
fi
if [[ "$es_arch" -eq 0 ]]; then
    err "Error: este instalador solo funciona en Arch Linux y derivadas."
    note "Detectado: ID=${OS_ID:-?} ID_LIKE=${OS_ID_LIKE:-} ($OS_RELEASE_FILE). No se hizo ningún cambio." >&2
    exit 1
fi

# --- Modo -------------------------------------------------------------------
# Sin --todo ni --solo-tema ni módulos, se pregunta: con gum, un menú
# interactivo (si se aborta con Ctrl-C o Esc, se cancela sin tocar nada);
# sin gum, la pregunta clásica, donde sin respuesta (o EOF) se instala
# todo. Con módulos no se pregunta: sin --todo no hay paquetes.
if [[ -z "$MODE" && "${#MODULES[@]}" -eq 0 ]]; then
    if [[ "$USE_GUM" -eq 1 ]]; then
        choice="$(gum choose --header.foreground 6 --cursor.foreground 6 --selected.foreground 6 --header "¿Qué quieres instalar?" "Todo (paquetes + tema)" "Solo el tema")" || choice=""
        case "$choice" in
            "Todo (paquetes + tema)") MODE=todo ;;
            "Solo el tema") MODE=tema ;;
            *)
                echo "Cancelado."
                exit 0
                ;;
        esac
    else
        info "¿Qué quieres instalar?"
        echo "  1) Todo: paquetes (pacman) + tema"
        echo "  2) Solo el tema del repo (dotfiles, sin paquetes)"
        printf "Elige 1 o 2 [1]: "
        read -r answer || answer=""
        case "$answer" in
            2) MODE=tema ;;
            *) MODE=todo ;;
        esac
    fi
fi
# Con módulos y sin modo: solo enlaces, sin paquetes.
[[ -z "$MODE" ]] && MODE=tema

# sudo solo si hace falta: si ya somos root, los comandos van directos.
if [[ "$(id -u)" -eq 0 ]]; then
    SUDO=""
else
    SUDO="sudo"
fi

# --- Respaldo ---------------------------------------------------------------
# Cada ejecución que respalda usa una carpeta con fecha y hora en
# ~/.local/share/dotfiles-backup/, creada solo si hace falta respaldar
# algo (así una segunda corrida sin cambios no deja carpetas nuevas).
BACKUP_DIR="$HOME/.local/share/dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
BACKUP_CREADO=0
BACKED_UP=0
asegurar_backup() {
    if [[ "$BACKUP_CREADO" -eq 0 ]]; then
        while [[ -e "$BACKUP_DIR" ]]; do
            BACKUP_DIR="$BACKUP_DIR-$$"
        done
        mkdir -p "$BACKUP_DIR"
        BACKUP_CREADO=1
    fi
}
# Mueve $1 (destino en $HOME) al respaldo, en su misma ruta relativa.
respaldar() {
    local dest="$1" rel="${1#"$HOME"/}"
    if [[ "$DRY_RUN" -eq 1 ]]; then
        note "[dry] respaldo: $rel"
    else
        asegurar_backup
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        mv "$dest" "$BACKUP_DIR/$rel"
        note "respaldo: $rel -> $BACKUP_DIR/$rel"
    fi
    BACKED_UP=$((BACKED_UP + 1))
}

# --- Enlaces archivo por archivo --------------------------------------------
# Se arma la lista de pares origen<TAB>destino-relativo según los módulos
# pedidos y luego se enlaza uno por uno (sin stow). Lo que ya está
# enlazado a este repo no se toca; lo demás se respalda antes.
LINK_LIST="$(mktemp)"
trap 'rm -f "$LINK_LIST"' EXIT
add_file() { # origen-en-repo destino-relativo-en-HOME
    printf '%s\t%s\n' "$REPO_DIR/$1" "$2" >> "$LINK_LIST"
}
add_tree() { # carpeta-en-repo carpeta-relativa-en-HOME
    local src="$REPO_DIR/$1" f
    [[ -d "$src" ]] || return 0
    while IFS= read -r f; do
        case "$f" in
            */.git/*|*/.gitkeep) continue ;;
        esac
        printf '%s\t%s\n' "$f" "$2/${f#"$src"/}" >> "$LINK_LIST"
    done < <(find "$src" \( -type f -o -type l \) | sort)
}
for mod in niri waybar fuzzel kitty swaylock swaync btop fastfetch yazi zathura; do
    want "$mod" && add_tree "$mod/.config/$mod" ".config/$mod"
done
if want gtk; then
    add_tree "gtk-3.0/.config/gtk-3.0" ".config/gtk-3.0"
    add_tree "gtk-4.0/.config/gtk-4.0" ".config/gtk-4.0"
fi
want nano && add_file "nano/.nanorc" ".nanorc"
if want zsh; then
    add_file "zsh/.zshrc" ".zshrc"
    add_file "zsh/.p10k.zsh" ".p10k.zsh"
    add_file "zsh/.p10k-monocromo.zsh" ".p10k-monocromo.zsh"
    add_tree ".oh-my-zsh/custom" ".oh-my-zsh/custom"
fi
want fonts && add_tree ".local/share/fonts" ".local/share/fonts"
if want base; then
    add_file "bash/.bashrc" ".bashrc"
    add_file "bash/.bash_logout" ".bash_logout"
    add_file "fonts/.fonts.conf" ".fonts.conf"
    add_file "base/.config/konsolerc" ".config/konsolerc"
    add_tree "base/.config/opencode" ".config/opencode"
    add_tree "nvim/.config/nvim" ".config/nvim"
    add_tree "nvim-lazy" ".local/share/nvim/lazy"
fi
sort -u "$LINK_LIST" -o "$LINK_LIST"

# --- Paquetes ---------------------------------------------------------------
# Solo en modo todo y sin --sin-paquetes. Se comprueba con pacman -Q qué
# falta antes de pedir sudo: si ya está todo, cero sudo y cero
# actualización. Si falta algo: sudo pacman -Syu --needed solo con los
# faltantes. En --dry-run se reporta el conteo real sin ejecutar nada.
info "Paquetes"
if [[ "$MODE" != "todo" ]]; then
    note "Solo el tema: no se instalan paquetes."
elif [[ "$SIN_PAQUETES" -eq 1 ]]; then
    note "--sin-paquetes: se salta la instalación de paquetes."
elif ! command -v pacman >/dev/null 2>&1; then
    warn "pacman no encontrado; se saltan los paquetes."
else
    MISSING=""
    MISSING_COUNT=0
    for pkg in $PACKAGES; do
        if ! pacman -Q "$pkg" >/dev/null 2>&1; then
            MISSING="${MISSING:+$MISSING }$pkg"
            MISSING_COUNT=$((MISSING_COUNT + 1))
        fi
    done
    if [[ "$MISSING_COUNT" -eq 0 ]]; then
        ok "Los paquetes ya están instalados; no hace falta sudo ni actualizar el sistema."
    elif [[ "$DRY_RUN" -eq 1 ]]; then
        note "[dry] Se actualizaría el sistema y se instalarían los $MISSING_COUNT paquetes que faltan: $MISSING"
    elif [[ -n "$SUDO" ]] && ! command -v sudo >/dev/null 2>&1; then
        warn "no hay sudo y no eres root; no se instalarán paquetes ($MISSING_COUNT faltantes)."
    else
        spin_note "Actualizando el sistema e instalando $MISSING_COUNT paquetes…"
        # $SUDO y $MISSING se expanden sin comillas a propósito: $SUDO
        # puede ir vacío (root) y la lista son varias palabras.
        # shellcheck disable=SC2086
        if spin "Instalando paquetes…" $SUDO pacman -Syu --needed $MISSING; then
            ok "Paquetes instalados: $MISSING"
        else
            warn "pacman falló; revisa la salida de arriba. Los enlaces siguen igual."
        fi
    fi
fi

# --- Oh My Zsh --------------------------------------------------------------
# Solo si se enlaza el .zshrc (instalación completa o módulo zsh) y falta
# ~/.oh-my-zsh/oh-my-zsh.sh. KEEP_ZSHRC=yes evita que su instalador toque
# el .zshrc: el respaldo y los enlaces de aquí se encargan. Si ya existe
# ~/.oh-my-zsh sin oh-my-zsh.sh (instalación rota o solo el custom), se
# respalda entero antes, porque el instalador de Oh My Zsh se niega a
# instalar sobre una carpeta existente. Tras instalar se verifica.
if want zsh; then
    info "Oh My Zsh"
    if [[ -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]]; then
        ok "Oh My Zsh ya está instalado."
    elif [[ "$DRY_RUN" -eq 1 ]]; then
        note "[dry] Se instalaría Oh My Zsh (los plugins y temas vienen en el repo)."
    else
        for cmd in curl git; do
            command -v "$cmd" >/dev/null 2>&1 || die "falta $cmd, necesario para instalar Oh My Zsh."
        done
        if [[ -e "$HOME/.oh-my-zsh" || -L "$HOME/.oh-my-zsh" ]]; then
            respaldar "$HOME/.oh-my-zsh"
        fi
        spin_note "Instalando Oh My Zsh…"
        spin "Instalando Oh My Zsh…" bash -c 'KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended'
        # Si la descarga falló, el comando de arriba puede salir en 0
        # igualmente (sh -c "" no falla), así que se verifica el resultado.
        if [[ ! -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]]; then
            die "no se pudo instalar Oh My Zsh (revisa tu conexión e inténtalo de nuevo)."
        fi
        ok "Oh My Zsh instalado."
    fi
fi

# --- Enlazar ----------------------------------------------------------------
info "Enlazando dotfiles"
LINKED=0
ALREADY=0
FONTS_CHANGED=0
while IFS="$(printf '\t')" read -r src rel; do
    dest="$HOME/$rel"
    if [[ ! -e "$src" && ! -L "$src" ]]; then
        warn "no existe $src, no se enlaza $rel."
        continue
    fi
    if [[ -L "$dest" || -e "$dest" ]]; then
        if [[ "$(readlink -f "$dest" 2>/dev/null || true)" == "$(readlink -f "$src" 2>/dev/null || true)" ]]; then
            ALREADY=$((ALREADY + 1))
            case "$rel" in *.sh) chmod +x "$dest" 2>/dev/null || true ;; esac
            continue
        fi
        respaldar "$dest"
    fi
    if [[ "$DRY_RUN" -eq 1 ]]; then
        note "[dry] enlazar $rel"
    else
        mkdir -p "$(dirname "$dest")"
        ln -s "$src" "$dest"
        case "$rel" in *.sh) chmod +x "$dest" 2>/dev/null || true ;; esac
    fi
    LINKED=$((LINKED + 1))
    case "$rel" in
        .local/share/fonts/*) FONTS_CHANGED=1 ;;
    esac
done < "$LINK_LIST"
if [[ "$DRY_RUN" -eq 1 ]]; then
    note "[dry] Se enlazarían $LINKED archivos ($ALREADY ya enlazados)."
elif [[ "$LINKED" -gt 0 ]]; then
    ok "Enlazados $LINKED archivos ($ALREADY ya estaban)."
else
    note "Todo ya estaba enlazado ($ALREADY archivos)."
fi
if [[ "$BACKED_UP" -gt 0 ]]; then
    if [[ "$DRY_RUN" -eq 1 ]]; then
        note "[dry] Se respaldarían $BACKED_UP archivos en: $BACKUP_DIR"
    else
        ok "Respaldo creado en: $BACKUP_DIR ($BACKED_UP archivos)"
    fi
else
    note "No había configuraciones previas que respaldar."
fi

# Caché de fuentes: solo si las fuentes entraron en esta corrida y algo
# cambió (o si se pidió el módulo fonts explícitamente), para que una
# segunda corrida completa no toque nada.
if want fonts; then
    fonts_explicito=0
    for m in "${MODULES[@]+"${MODULES[@]}"}"; do
        [[ "$m" == "fonts" ]] && fonts_explicito=1
    done
    if [[ "$FONTS_CHANGED" -eq 1 || "$fonts_explicito" -eq 1 ]]; then
        if [[ "$DRY_RUN" -eq 1 ]]; then
            note "[dry] Se reconstruiría la caché de fuentes (fc-cache)."
        elif command -v fc-cache >/dev/null 2>&1; then
            fc-cache -f "$HOME/.local/share/fonts" >/dev/null 2>&1 || true
            ok "Caché de fuentes reconstruida."
        fi
    fi
fi

# --- Sistema (solo si se pide el módulo) ------------------------------------
# Tema GTK a /usr/share/themes/<nombre> (el nombre sale de index.theme) y
# lightdm-gtk-greeter.conf a /etc/lightdm/, con sudo. En la instalación
# completa se salta con una nota; con otros módulos ni se menciona.
if want system; then
    info "Sistema"
    tema_nombre="$(grep -m1 '^GtkTheme=' "$REPO_DIR/system/gtk-theme-monocromo/index.theme" 2>/dev/null | cut -d= -f2- || true)"
    [[ -n "$tema_nombre" ]] || tema_nombre="$(grep -m1 '^Name=' "$REPO_DIR/system/gtk-theme-monocromo/index.theme" 2>/dev/null | cut -d= -f2- || true)"
    case "$tema_nombre" in
        ''|*[!A-Za-z0-9._-]*) tema_nombre="Monocromo" ;;
    esac
    tema_dest="/usr/share/themes/$tema_nombre"
    if [[ "$DRY_RUN" -eq 1 ]]; then
        note "[dry] Se copiaría el tema GTK a $tema_dest y lightdm-gtk-greeter.conf a /etc/lightdm/ (con sudo)."
    elif [[ -n "$SUDO" ]] && ! command -v sudo >/dev/null 2>&1; then
        die "no hay sudo y no eres root; no se puede instalar el módulo system."
    else
        spin_note "Instalando el tema del sistema en $tema_dest…"
        # shellcheck disable=SC2086
        if spin "Instalando el tema del sistema…" $SUDO sh -c 'mkdir -p "$1" /etc/lightdm && cp -a "$2"/. "$1"/ && cp "$3" /etc/lightdm/lightdm-gtk-greeter.conf' sh "$tema_dest" "$REPO_DIR/system/gtk-theme-monocromo" "$REPO_DIR/system/lightdm-gtk-greeter.conf"; then
            ok "Tema GTK instalado en $tema_dest y LightDM en /etc/lightdm/lightdm-gtk-greeter.conf."
        else
            die "no se pudo instalar el módulo system (revisa la salida de arriba)."
        fi
    fi
elif [[ "${#MODULES[@]}" -eq 0 ]]; then
    note "El módulo system (tema GTK y LightDM) no se instala en la instalación completa; pídelo con: bash install.sh system"
fi

# --- Opcionales de AUR ------------------------------------------------------
# waypaper (lo lanza la config de niri) solo está en AUR: se avisa sin
# fallar. Solo en modo todo, que es cuando se habla de paquetes.
if [[ "$MODE" == "todo" ]]; then
    for pkg in $AUR_OPCIONALES; do
        if command -v pacman >/dev/null 2>&1 && pacman -Q "$pkg" >/dev/null 2>&1; then
            ok "Opcional de AUR ya instalado: $pkg"
        else
            warn "Opcional de AUR (no se instala con pacman): $pkg — instálalo con tu helper de AUR si lo quieres."
        fi
    done
fi

# --- Shell por defecto ------------------------------------------------------
# Solo en instalación completa o con el módulo zsh, y solo si $SHELL aún
# no es zsh. Enter = sí, EOF = no; con gum, confirm Sí/No (abortar = no).
# En --dry-run solo se anuncia.
if want zsh; then
    shell_actual="$(basename "${SHELL:-}")"
    if [[ "$shell_actual" == "zsh" ]]; then
        note "Tu shell por defecto ya es zsh."
    elif [[ "$DRY_RUN" -eq 1 ]]; then
        note "[dry] Se preguntaría si quieres que zsh sea tu shell por defecto (chsh)."
    else
        ZSH_BIN="$(command -v zsh || true)"
        if [[ -z "$ZSH_BIN" ]]; then
            warn "zsh no está instalado; instálalo para usar estos dotfiles."
        else
            warn "Tu shell por defecto sigue siendo ${SHELL:-desconocida}, no zsh."
            if [[ "$USE_GUM" -eq 1 ]]; then
                if gum confirm "¿Cambiar tu shell a zsh?" --default --affirmative="Sí" --negative="No" --selected.background 6 --prompt.foreground 6; then
                    answer="s"
                else
                    answer="n"
                fi
            else
                printf '%b¿La cambio a zsh con chsh? [S/n] %b' "$C_BOLD" "$C_RESET"
                if read -r answer; then
                    : # Enter (respuesta vacía) cuenta como sí.
                elif [[ -z "$answer" ]]; then
                    answer="n" # EOF cuenta como no.
                fi
            fi
            case "$answer" in
                n|N|no|No|NO)
                    note "No se cambió. Entra a zsh con: zsh"
                    ;;
                *)
                    if chsh -s "$ZSH_BIN"; then
                        ok "Listo: zsh ya es tu shell por defecto."
                        note "Cierra y vuelve a abrir la terminal para que tome efecto."
                    else
                        warn "No se pudo cambiar la shell. Hazlo a mano con: chsh -s $ZSH_BIN"
                    fi
                    ;;
            esac
        fi
    fi
fi

echo
if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '%bFin del modo de prueba.%b\n' "$C_GREEN$C_BOLD" "$C_RESET"
else
    printf '%b¡Listo!%b %bReinicia tu sesión para aplicar los cambios.%b\n' \
        "$C_GREEN$C_BOLD" "$C_RESET" "$C_DIM" "$C_RESET"
    if [[ "${#MODULES[@]}" -gt 0 ]]; then
        ok "Módulos instalados: ${MODULES[*]}"
    elif [[ "$MODE" == "tema" ]]; then
        note "Solo se instaló el tema (sin paquetes)."
    fi
    if [[ "$BACKED_UP" -gt 0 ]]; then
        note "Tus configuraciones anteriores están en $BACKUP_DIR; uninstall.sh restaura el respaldo más reciente."
    fi
fi
