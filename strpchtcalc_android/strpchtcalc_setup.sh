#!/data/data/com.termux/files/usr/bin/bash
set -u
DATA_DIR="$HOME/storage/shared/strpchtcalc_data"
JSON="$DATA_DIR/strpchtcalc.json"
finish() { echo; read -r -p 'Appuie sur Entrée pour revenir...' _; exit "$1"; }
clear
echo 'strpchtcalc_android - Setup / Update'
if [[ ! -d $HOME/storage/shared ]]; then
    termux-setup-storage || finish 1
fi
if [[ ! -d $HOME/storage/shared ]]; then echo 'Accès au stockage indisponible. Relance le setup.'; finish 1; fi
if ! command -v jq >/dev/null; then
    pkg install -y jq || finish 1
fi
mkdir -p "$DATA_DIR" || finish 1
if [[ ! -e $JSON ]]; then
    tmp=$(mktemp "$DATA_DIR/.initial.XXXXXXXX") || finish 1
    if ! printf '{"urssaf_rate":27.8,"usd_to_eur":0.91}\n' > "$tmp" || ! mv -n "$tmp" "$JSON"; then
        rm -f "$tmp"; echo 'Échec de création du JSON.'; finish 1
    fi
    rm -f "$tmp"
else
    echo 'Paramètres existants conservés.'
fi
if ! jq -e '(.urssaf_rate | type == "number" and . >= 0 and . <= 100) and (.usd_to_eur | type == "number" and . > 0 and . <= 100)' "$JSON" >/dev/null; then
    echo 'JSON invalide. Aucun fichier écrasé.'; finish 1
fi
echo 'Setup terminé.'
finish 0
