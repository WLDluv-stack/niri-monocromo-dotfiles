#!/usr/bin/env bash
#
# uninstall.sh — Desinstala los dotfiles de niri: quita los enlaces que
# apuntan a este repo (módulos y raíz) y restaura el respaldo más
# reciente de ~/.local/share/dotfiles-backup/ (el respaldo se conserva).
# No desinstala paquetes, no toca system/ (/usr/share/themes ni
# /etc/lightdm) y no cambia la shell por defecto.
# Uso: bash uninstall.sh [--si]
#
set -euo pipefail

# Misma salida bonita que install.sh: "::" en cian, "✓" verde, "!"
# amarillo atenuado, notas atenuadas y "✗" rojo. Colores solo en
# terminal (o FORCE_COLOR=1) y nunca con NO_COLOR.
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
info() { printf '%b::%b %b%s%b\n' "$C_CYAN" "$C_RESET" "$C_BOLD" "$1" "$C_RESET"; }
ok()   { printf '  %b✓%b %s\n' "$C_GREEN" "$C_RESET" "$1"; }
note() { printf '  %b%s%b\n' "$C_DIM" "$1" "$C_RESET"; }
warn() { printf '  %b!%b %b%s%b\n' "$C_YELLOW" "$C_RESET" "$C_DIM" "$1" "$C_RESET"; }
err()  { printf '  %b✗%b %s\n' "$C_RED" "$C_RESET" "$1" >&2; }

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
    cat <<'EOF'
Uso: bash uninstall.sh [--si]

Quita los enlaces de los dotfiles que apuntan a este repo y restaura
el respaldo más reciente de ~/.local/share/dotfiles-backup/ (se
conserva). No desinstala paquetes, no toca el tema del sistema
(/usr/share/themes, /etc/lightdm) ni cambia la shell por defecto.

Opciones:
  --si       No pide confirmación.
  -h, --help Muestra esta ayuda.
EOF
}

CONFIRM=1
for arg in "$@"; do
    case "$arg" in
        --si) CONFIRM=0 ;;
        -h|--help) usage; exit 0 ;;
        *)
            err "Opción desconocida: $arg"
            usage >&2
            exit 1
            ;;
    esac
done

BACKUP_PARENT="$HOME/.local/share/dotfiles-backup"
LATEST=""
if [[ -d "$BACKUP_PARENT" ]]; then
    LATEST="$(ls -d "$BACKUP_PARENT"/*/ 2>/dev/null | sort | tail -n 1 || true)"
fi

if [[ "$CONFIRM" -eq 1 ]]; then
    info "Desinstalar dotfiles de niri"
    echo "  Esto quitará los enlaces que apuntan a $REPO_DIR."
    if [[ -n "$LATEST" ]]; then
        echo "  Y restaurará el respaldo más reciente: $LATEST (se conserva)."
    else
        echo "  No hay ningún respaldo para restaurar."
    fi
    printf "¿Seguro? [s/N] "
    read -r answer || answer=""
    case "$answer" in
        s|S|si|sí|y|Y|yes) ;;
        *)
            echo "Cancelado, no se hizo ningún cambio."
            exit 0
            ;;
    esac
fi

# Quita $1 si es un enlace que apunta dentro del repo. Vale tanto para
# los enlaces archivo por archivo de install.sh como para los enlaces de
# carpeta enteros de instaladores anteriores.
REMOVED=0
remove_link() {
    local dest="$1" target=""
    [[ -L "$dest" ]] || return 0
    target="$(readlink -f "$dest" 2>/dev/null || true)"
    case "$target" in
        "$REPO_DIR"|"$REPO_DIR"/*)
            rm "$dest"
            REMOVED=$((REMOVED + 1))
            ;;
    esac
}
# Quita los enlaces de una carpeta del repo en su destino de $HOME:
# primero el enlace de carpeta entero si lo hubiera, y si no, archivo
# por archivo.
remove_tree() { # carpeta-en-repo carpeta-relativa-en-HOME
    local src="$REPO_DIR/$1" f
    remove_link "$HOME/$2"
    [[ -d "$src" ]] || return 0
    while IFS= read -r f; do
        case "$f" in
            */.git/*|*/.gitkeep) continue ;;
        esac
        remove_link "$HOME/$2/${f#"$src"/}"
    done < <(find "$src" \( -type f -o -type l \) | sort)
}

info "Quitando enlaces"
# Raíz y módulos, en espejo de install.sh (system no se toca).
for name in .bashrc .bash_logout .fonts.conf .profile .nanorc \
            .zshrc .p10k.zsh .p10k-monocromo.zsh; do
    remove_link "$HOME/$name"
done
remove_link "$HOME/.config/konsolerc"
for mod in niri waybar fuzzel kitty swaylock swaync btop fastfetch yazi zathura; do
    remove_tree "$mod/.config/$mod" ".config/$mod"
done
remove_tree "gtk-3.0/.config/gtk-3.0" ".config/gtk-3.0"
remove_tree "gtk-4.0/.config/gtk-4.0" ".config/gtk-4.0"
remove_tree ".oh-my-zsh/custom" ".oh-my-zsh/custom"
remove_tree ".local/share/fonts" ".local/share/fonts"
remove_tree "base/.config/opencode" ".config/opencode"
remove_tree "nvim/.config/nvim" ".config/nvim"
remove_tree ".config/cmus" ".config/cmus"
remove_tree "nvim-lazy" ".local/share/nvim/lazy"
if [[ "$REMOVED" -gt 0 ]]; then
    ok "Enlaces quitados: $REMOVED"
else
    note "No había enlaces de este repo que quitar."
fi

# Restaura el respaldo más reciente (se conserva).
if [[ -n "$LATEST" ]]; then
    cp -a "$LATEST/." "$HOME/"
    ok "Respaldo restaurado desde: $LATEST (el respaldo se conserva)."
else
    note "No había respaldo que restaurar."
fi

echo
printf '%b¡Listo!%b %bLos paquetes no se desinstalaron, el tema del sistema no se tocó y la shell por defecto no se cambió.%b\n' \
    "$C_GREEN$C_BOLD" "$C_RESET" "$C_DIM" "$C_RESET"
