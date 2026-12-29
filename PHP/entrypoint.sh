#!/bin/bash
set -euo pipefail

PLUGINS_ROOT="${PLUGINS_ROOT:-/var/www/moodle-plugins}"
PLUGIN_CONF="${PLUGIN_CONF:-/usr/local/etc/moodle/plugin.conf}"

if [ -d "/var/www/html/public" ]; then
    DOCROOT="/var/www/html/public"
else
    DOCROOT="/var/www/html"
fi

link_plugin() {
    local rel_src="$1"
    local rel_dest="$2"

    [ -z "$rel_src" ] || [ -z "$rel_dest" ] && return 0

    # Supporta sia path relativo a PLUGINS_ROOT sia path assoluto esplicito.
    local src
    if [[ "$rel_src" = /* ]]; then
        src="$rel_src"
    else
        src="$PLUGINS_ROOT/$rel_src"
    fi

    if [ ! -d "$src" ]; then
        echo "--> Avviso: sorgente plugin non trovata: $src (salto)"
        return 0
    fi

    local target_link="$DOCROOT/$rel_dest"
    mkdir -p "$(dirname "$target_link")"

    if [ -L "$target_link" ] || [ ! -e "$target_link" ]; then
        ln -sfn "$src" "$target_link"
        echo "--> Symlink $rel_dest -> $src"
    else
        echo "--> Avviso: $target_link esiste già e non è un symlink; lascio invariato."
    fi
}

if [ -f "$PLUGIN_CONF" ]; then
    while IFS= read -r raw_line || [ -n "$raw_line" ]; do
        line="${raw_line%$'\r'}"
        line="${line#"${line%%[![:space:]]*}"}"
        line="${line%"${line##*[![:space:]]}"}"

        [ -z "$line" ] && continue
        case "$line" in
            \#*) continue ;;
        esac

        rel_src="${line%%:*}"
        rel_dest="${line#*:}"
        link_plugin "$rel_src" "$rel_dest"
    done < "$PLUGIN_CONF"
fi

exec "$@"