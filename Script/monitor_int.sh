#!/bin/bash

# Style et Couleurs
CYAN='\033[0;36m'; GREEN='\033[0;32m'; BLUE='\033[0;34m'
YELLOW='\033[1;33m'; RED='\033[0;31m'; BOLD='\033[1m'; NC='\033[0m'

# 1. Sélection de l'interface
interfaces=$(awk -F: 'NR>2 {print $1}' /proc/net/dev | tr -d ' ')
echo -e "${BOLD}📡 Moniteur Réseau | Sélection de l'interface :${NC}"
select INTERFACE in $interfaces; do
    [ -n "$INTERFACE" ] && break || echo "Sélection invalide."
done

format_speed() {
    local b=$1
    if [ "$b" -lt 1024 ]; then echo "${b} B/s"
    elif [ "$b" -lt 1048576 ]; then printf "%.1f KB/s" $(echo "$b/1024" | bc -l)
    else printf "%.1f MB/s" $(echo "$b/1048576" | bc -l)
    fi
}

alert() {
    [ "$1" -eq 0 ] && echo -e "${NC}$1" || echo -e "${RED}${BOLD}$1${NC}"
}

get_stats() { grep "$INTERFACE" /proc/net/dev | sed "s/$INTERFACE://"; }

read -a old < <(get_stats)
tput civis
trap "tput cnorm; clear; exit" INT TERM

while true; do
    sleep 1
    read -a new < <(get_stats)
    
    rx_diff=$((new[0] - old[0]))
    tx_diff=$((new[8] - old[8]))
    
    cols=$(tput cols)
    # Largeur d'une colonne (environ 45% de l'écran)
    col_w=$((cols / 2 - 5))

    printf "\033[H"
    
    # Header stylisé
    echo -e "${CYAN}$(printf '%.0s━' $(seq 1 $cols))${NC}"
    printf "${BOLD}%s %s %s${NC}\n" "  [ RECEIVE ]" "$(printf '%*s' $((cols - 30)) "INTERFACE: $INTERFACE")" "[ TRANSMIT ]  "
    echo -e "${CYAN}$(printf '%.0s━' $(seq 1 $cols))${NC}"

    # Fonction pour imprimer une ligne en miroir (Gauche vs Droite)
    print_row() {
        local label_l=$1 val_l=$2 label_r=$3 val_r=$4 color_l=$5 color_r=$6
        # Colonne Gauche
        printf "  ${color_l}%-18s : %-15b${NC}" "$label_l" "$val_l"
        # Espace central avec séparateur
        printf "%*s │ %*s" $(( (cols/2) - 37 )) "" 0 ""
        # Colonne Droite
        printf "${color_r}%15b : %-18s${NC}  \n" "$val_r" "$label_r"
    }

    echo ""
    print_row "▼ Vitesse" "$(format_speed $rx_diff)" "Vitesse ▲" "$(format_speed $tx_diff)" "$GREEN" "$BLUE"
    print_row "Paquets reçus" "${new[1]}" "Paquets envoyés" "${new[9]}" "$NC" "$NC"
    echo ""
    print_row "Données corr." "$(alert ${new[2]})" "Échecs envoi" "$(alert ${new[10]})" "$NC" "$NC"
    print_row "Paquets perdus" "$(alert ${new[3]})" "Rejets (Satur.)" "$(alert ${new[11]})" "$NC" "$NC"
    print_row "File d'attente" "$(alert ${new[4]})" "File d'attente" "$(alert ${new[12]})" "$NC" "$NC"
    print_row "Multidiffusion" "${new[7]}" "Collisions" "$(alert ${new[13]})" "$NC" "$NC"
    echo ""

    echo -e "${CYAN}$(printf '%.0s━' $(seq 1 $cols))${NC}"
    # Footer responsive
    footer_text="  CTRL+C pour quitter  •  $(date +%T)"
    printf "${BOLD}${YELLOW}%s${NC}%*s\n" "$footer_text" $((cols - ${#footer_text})) "Statut: ACTIF "
    
    old=("${new[@]}")
done