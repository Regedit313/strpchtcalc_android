#!/data/data/com.termux/files/usr/bin/bash
set -u
APP_DIR="$HOME/storage/shared/strpchtcalc_android"
DATA_DIR="$HOME/storage/shared/strpchtcalc_data"
JSON="$DATA_DIR/strpchtcalc.json"
pause() { echo; read -r -p 'Appuie sur Entrée...' _; }
# Convert a decimal to an integer with six decimal places, without floating point.
scaled() {
    local s=${1/,/.} a b
    [[ $s =~ ^[0-9]{1,9}(\.[0-9]{1,6})?$ ]] || return 1
    a=${s%%.*}; b=0
    if [[ $s == *.* ]]; then b=${s#*.}; fi
    b=${b}000000; b=${b:0:6}
    printf '%s\n' "$((10#$a * 1000000 + 10#$b))"
}
init_settings() {
    local tmp
    if [[ ! -d $HOME/storage/shared ]]; then
        echo 'Accès au stockage indisponible. Lance le setup (9).'; return 1
    fi
    mkdir -p "$DATA_DIR" || { echo 'Création du dossier de données impossible.'; return 1; }
    if [[ ! -e $JSON && ! -L $JSON ]]; then
        tmp=$(mktemp "$DATA_DIR/.initial.XXXXXXXX") || return 1
        if ! printf '{"urssaf_rate":27.8,"usd_to_eur":0.91}\n' > "$tmp" || ! mv -n "$tmp" "$JSON"; then
            rm -f "$tmp"; echo 'Échec de création du JSON.'; return 1
        fi
        rm -f "$tmp"
    fi
    if ! command -v jq >/dev/null; then
        echo 'jq absent. Lance le setup (9).'; return 1
    fi
    if ! load_settings; then
        echo 'JSON invalide ou inaccessible. Aucun fichier écrasé.'; return 1
    fi
}
load_settings() {
    local a b
    command -v jq >/dev/null || return 1
    a=$(jq -er '.urssaf_rate | numbers' "$JSON") || return 1
    b=$(jq -er '.usd_to_eur | numbers' "$JSON") || return 1
    RATE=$(scaled "$a") || return 1
    FX=$(scaled "$b") || return 1
    (( RATE <= 100000000 && FX > 0 && FX <= 100000000 )) || return 1
    RATE_TEXT=${a/./,}; FX_TEXT=${b/./,}
}
money() { printf '%d,%02d' "$(($1 / 100))" "$(($1 % 100))"; }
# Split multiplication to avoid overflow with large inputs.
net_cents() { local c=$1 d=100000000 n=$((100000000-RATE)); echo "$((c/d*n + c%d*n/d))"; }
show_euros() {
    local gross=$1 net tax
    net=$(net_cents "$gross"); tax=$((gross-net))
    if [[ ${2:-} == red ]]; then
        printf 'URSSAF (%s %%) : \033[31m%s €\033[0m\nNet : %s €\n' "$RATE_TEXT" "$(money "$tax")" "$(money "$net")"
    else
    printf 'URSSAF (%s %%) : %s €\nNet : %s €\n' "$RATE_TEXT" "$(money "$tax")" "$(money "$net")"
    fi
}
show_tokens() {
    local t=$1 usd gross
    usd=$((t*5)); gross=$((usd*FX/1000000))
    printf 'Tokens : %s\nDollars : %s $\nEuros (1 $ = %s €) : \033[32m%s €\033[0m\n' "$t" "$(money "$usd")" "$FX_TEXT" "$(money "$gross")"
    show_euros "$gross"
}
read_tokens() {
    local s
    read -r -p "$1 : " s || return 1
    [[ -n $s && $s != 0 ]] || return 1
    if ! [[ $s =~ ^[0-9]{1,9}$ ]]; then echo 'Tokens invalides.' >&2; return 2; fi
    TOKENS=$((10#$s))
}
calc_simple() {
    clear; echo 'Calcul simple'; echo
    read_tokens 'Tokens'; local rc=$?
    if ((rc)); then if ((rc==2)); then pause; fi; return; fi
    echo; show_tokens "$TOKENS"; pause
}
calc_session() {
    local start end rc s
    clear; echo 'Calcul de session'; echo
    # Zero is a valid starting balance; empty input cancels.
    read -r -p 'Tokens début : ' s || return
    [[ -n $s ]] || return
    if ! [[ $s =~ ^[0-9]{1,9}$ ]]; then echo 'Tokens invalides.'; pause; return; fi
    start=$((10#$s))
    read_tokens 'Tokens fin'; rc=$?
    if ((rc)); then if ((rc==2)); then pause; fi; return; fi
    end=$TOKENS
    if ((end<start)); then echo 'Solde final inférieur au solde initial.'; pause; return; fi
    echo; echo 'SESSION'; show_tokens "$((end-start))"; echo; echo 'TOTAL'; show_tokens "$end"; pause
}
calc_urssaf() {
    local s v
    clear; echo 'Calcul URSSAF'; echo
    read -r -p 'Montant (€) : ' s || return
    [[ -n $s && $s != 0 ]] || return
    s=${s/,/.}
    if ! [[ $s =~ ^[0-9]{1,9}(\.[0-9]{1,2})?$ ]]; then echo 'Montant invalide.'; pause; return; fi
    v=$(scaled "$s") || return
    echo; printf 'Montant reçu : %s €\n' "$(money "$((v/10000))")"; show_euros "$((v/10000))" red; pause
}
change_setting() {
    local key=$1 s v tmp
    clear; echo "$2"; echo
    if [[ $key == urssaf_rate ]]; then
        echo "Actuel : $RATE_TEXT %"; echo
        read -r -p 'Nouveau taux (%) : ' s || return
        [[ -n $s ]] || return
    else
        echo "Actuel : $FX_TEXT"; echo
        read -r -p 'Nouveau taux : ' s || return
        [[ -n $s && $s != 0 ]] || return
    fi
    v=$(scaled "$s") || { echo 'Valeur invalide.'; pause; return; }
    if ((v>100000000)) || { [[ $key == usd_to_eur ]] && ((v==0)); }; then echo 'Valeur invalide.'; pause; return; fi
    tmp=$(mktemp "$DATA_DIR/.settings.XXXXXXXX") || { echo 'Écriture impossible.'; pause; return; }
    if jq --arg k "$key" --argjson v "$v" '.[$k] = ($v / 1000000)' "$JSON" > "$tmp" && mv -f "$tmp" "$JSON"; then echo 'Paramètre enregistré.'; else echo 'Écriture impossible.'; rm -f "$tmp"; fi
    pause
}
settings() {
    local choice
    while load_settings; do
        clear; echo 'Paramètres'; echo
        echo "1) URSSAF : $RATE_TEXT %"; echo "2) USD/EUR : $FX_TEXT"; echo; echo '0) Retour'; echo
        read -r -p 'Choix : ' choice || return
        case $choice in 1) change_setting urssaf_rate 'Taux URSSAF';; 2) change_setting usd_to_eur 'Conversion USD/EUR';; 0|'') return;; esac
    done
}
main() {
    local choice
    clear
    if ! init_settings; then pause; fi
    while true; do
        clear; echo 'strpchtcalc_android'; echo
        if load_settings; then
            printf '1 $ = %s €\nURSSAF : %s %%\n\n' "$FX_TEXT" "$RATE_TEXT"
        else
            echo 'Taux indisponibles.'; echo
        fi
        echo '1) Calcul simple'; echo '2) Calcul de session'; echo '3) Calcul URSSAF'; echo; echo '8) Paramètres'; echo '9) Setup / Update'; echo; echo '0) Quitter'; echo
        read -r -p 'Choix : ' choice || return
        case $choice in
            0|'') return;;
            9) clear; bash "$APP_DIR/strpchtcalc_setup.sh";;
            1|2|3|8) if ! init_settings; then pause; continue; fi
                case $choice in 1) calc_simple;; 2) calc_session;; 3) calc_urssaf;; 8) settings;; esac;;
        esac
    done
}
main
