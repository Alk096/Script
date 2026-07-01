#!/bin/bash

# ── Configuration ─────────────────────────────────────────────
LOG_DIR="$HOME/.bandwidth-monitor"
LOG_FILE="$LOG_DIR/traffic.log"
mkdir -p "$LOG_DIR"

# ── Couleurs ──────────────────────────────────────────────
RESET="\033[0m"
BOLD="\033[1m"
WHITE="\033[97m"
BLACK="\033[30m"
GRAY="\033[90m"
SILVER="\033[37m"
CYAN="\033[96m"
GREEN="\033[92m"
YELLOW="\033[93m"
MAGENTA="\033[95m"
BLUE="\033[94m"
RED="\033[91m"
ORANGE="\033[38;5;208m"
BG_CYAN="\033[46m"
BG_GREEN="\033[42m"
BG_YELLOW="\033[43m"
BG_BLUE="\033[44m"
BG_MAGENTA="\033[45m"
BG_RED="\033[41m"
BG_BLACK="\033[40m"
BG_DARK="\033[48;5;235m"
BG_ORANGE="\033[48;5;208m"


# ══════════════════════════════════════════════════════════════
# UTILITAIRES D'AFFICHAGE
# ══════════════════════════════════════════════════════════════

cls() { clear; }

line_simple() {
    echo -e "${GRAY}  ────────────────────────────────────────────────────────────${RESET}"
}

line_double() {
    echo -e "${CYAN}  ════════════════════════════════════════════════════════════${RESET}"
}

line_thick() {
    echo -e "${MAGENTA}  ████████████████████████████████████████████████████████████${RESET}"
}

show_banner() {
    echo ""
    line_thick
    echo -e "${BG_BLACK}${CYAN}${BOLD}                                                              ${RESET}"
    echo -e "${BG_BLACK}${CYAN}${BOLD}   ██████╗  █████╗ ███╗   ██╗██████╗ ██╗    ██╗██╗██████╗   ${RESET}"
    echo -e "${BG_BLACK}${CYAN}${BOLD}   ██╔══██╗██╔══██╗████╗  ██║██╔══██╗██║    ██║██║██╔══██╗  ${RESET}"
    echo -e "${BG_BLACK}${CYAN}${BOLD}   ██████╔╝███████║██╔██╗ ██║██║  ██║██║ █╗ ██║██║██║  ██║  ${RESET}"
    echo -e "${BG_BLACK}${CYAN}${BOLD}   ██╔══██╗██╔══██║██║╚██╗██║██║  ██║██║███╗██║██║██║  ██║  ${RESET}"
    echo -e "${BG_BLACK}${GREEN}${BOLD}   ██████╔╝██║  ██║██║ ╚████║██████╔╝╚███╔███╔╝██║██████╔╝  ${RESET}"
    echo -e "${BG_BLACK}${GREEN}${BOLD}   ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝  ╚══╝╚══╝ ╚═╝╚═════╝  ${RESET}"
    echo -e "${BG_BLACK}${GRAY}                                                              ${RESET}"
    echo -e "${BG_BLACK}${YELLOW}${BOLD}       M O N I T E U R   D E   B A N D E   P A S S A N T E   ${RESET}"
    echo -e "${BG_BLACK}${GRAY}                Surveillance réseau en temps réel             ${RESET}"
    echo -e "${BG_BLACK}${GRAY}                                                              ${RESET}"
    line_thick
    echo ""
}
# ══════════════════════════════════════════════════════════════
# FORMATAGE DES TAILLES
# ══════════════════════════════════════════════════════════════

format_bytes() {
    local bytes=$1
    if   [ "$bytes" -ge 1073741824 ]; then echo "$(( bytes / 1073741824 )) GB/s"
    elif [ "$bytes" -ge 1048576    ]; then echo "$(( bytes / 1048576 )) MB/s"
    elif [ "$bytes" -ge 1024       ]; then echo "$(( bytes / 1024 )) KB/s"
    else                                   echo "${bytes} B/s"
    fi
}

format_total() {
    local bytes=$1
    if   [ "$bytes" -ge 1073741824 ]; then
        awk "BEGIN{printf \"%.2f GB\", $bytes/1073741824}"
    elif [ "$bytes" -ge 1048576    ]; then
        awk "BEGIN{printf \"%.2f MB\", $bytes/1048576}"
    elif [ "$bytes" -ge 1024       ]; then
        awk "BEGIN{printf \"%.2f KB\", $bytes/1024}"
    else
        echo "${bytes} B"
    fi
}

# ══════════════════════════════════════════════════════════════
# LECTURE DES OCTETS RX / TX
# ══════════════════════════════════════════════════════════════

get_bytes() {
    local iface="$1"
    awk -v iface="$iface:" '$1==iface { print $2, $10 }' /proc/net/dev
}

# ══════════════════════════════════════════════════════════════
# TABLEAU COMPLET /proc/net/dev — TOUTES LES COLONNES
# ══════════════════════════════════════════════════════════════

show_proc_table() {
    local iface="$1"

    echo ""
    echo -e "  ${BOLD}${YELLOW}  ┌──────────────────────────────────────────────────────────┐${RESET}"
    echo -e "  ${BOLD}${YELLOW}  │       STATISTIQUES BRUTES  /proc/net/dev                 │${RESET}"
    echo -e "  ${BOLD}${YELLOW}  └──────────────────────────────────────────────────────────┘${RESET}"
    echo ""

    # ── Section RECEIVE ────────────────────────────────────────
    echo -e "  ${BG_BLUE}${WHITE}${BOLD}  ◄ RECEIVE — trafic entrant                                  ${RESET}"
    echo ""
    printf "  ${BOLD}${CYAN}  %-13s %15s %9s %5s %5s %5s %6s %5s %6s${RESET}\n" \
        "Interface" "bytes" "packets" "errs" "drop" "fifo" "frame" "comp" "mcast"
    line_simple

    awk -v iface="$iface:" \
        -v c="\033[96m" -v w="\033[97m" -v g="\033[92m" \
        -v y="\033[93m" -v r="\033[91m" -v gr="\033[90m" \
        -v b="\033[1m"  -v rs="\033[0m" '
    NR>2 {
        name=$1; gsub(/:/, "", name)
        if (iface!="" && $1!=iface) next
        ec=(+$4>0)?r:gr; dc=(+$5>0)?r:gr
        fc=(+$6>0)?y:gr; fr=(+$7>0)?y:gr
        printf "  "c b"%-13s"rs"  "w"%15s"rs"  "g"%7s"rs"  "ec"%5s"rs"  "dc"%5s"rs"  "fc"%5s"rs"  "fr"%6s"rs"  "gr"%5s %6s"rs"\n",
            name,$2,$3,$4,$5,$6,$7,$8,$9
    }' /proc/net/dev

    echo ""

    # ── Section TRANSMIT ───────────────────────────────────────
    echo -e "  ${BG_GREEN}${BLACK}${BOLD}  ► TRANSMIT — trafic sortant                                 ${RESET}"
    echo ""
    printf "  ${BOLD}${GREEN}  %-13s %15s %9s %5s %5s %5s %6s %5s %5s${RESET}\n" \
        "Interface" "bytes" "packets" "errs" "drop" "fifo" "colls" "carr" "comp"
    line_simple

    awk -v iface="$iface:" \
        -v c="\033[96m" -v w="\033[97m" -v g="\033[92m" \
        -v y="\033[93m" -v r="\033[91m" -v gr="\033[90m" \
        -v o="\033[38;5;208m" -v b="\033[1m" -v rs="\033[0m" '
    NR>2 {
        name=$1; gsub(/:/, "", name)
        if (iface!="" && $1!=iface) next
        ec=(+$12>0)?r:gr; dc=(+$13>0)?r:gr
        cc=(+$15>0)?o:gr; ca=(+$16>0)?y:gr
        printf "  "c b"%-13s"rs"  "w"%15s"rs"  "g"%7s"rs"  "ec"%5s"rs"  "dc"%5s"rs"  "gr"%5s"rs"  "cc"%6s"rs"  "ca"%5s"rs"  "gr"%5s"rs"\n",
            name,$10,$11,$12,$13,$14,$15,$16,$17
    }' /proc/net/dev

    echo ""
    echo -e "  ${GRAY}  Légende :  ${RED}rouge${RESET}${GRAY} = erreur/drop > 0   ${YELLOW}jaune${RESET}${GRAY} = attention   ${ORANGE}orange${RESET}${GRAY} = collisions   ${GRAY}gris = 0 (normal)${RESET}"
    echo ""
}

# ══════════════════════════════════════════════════════════════
# LISTE DES INTERFACES
# ══════════════════════════════════════════════════════════════

list_interfaces() {
    echo ""
    echo -e "  ${BG_DARK}${MAGENTA}${BOLD}   INTERFACES RÉSEAU DISPONIBLES                              ${RESET}"
    echo ""

    local i=1
    while IFS= read -r rawline; do
        local name rx tx
        name=$(echo "$rawline" | awk '{n=$1; gsub(/:/, "", n); print n}')
        rx=$(echo "$rawline"   | awk '{print $2}')
        tx=$(echo "$rawline"   | awk '{print $10}')

        local icon color
        case "$name" in
            eth*|enp*|eno*) icon="ETH" ; color="$CYAN"    ;;
            wl*|wlp*)     icon="WIF" ; color="$GREEN"   ;;
            lo)             icon="LO " ; color="$GRAY"    ;;
            docker*|veth*)  icon="DOC" ; color="$YELLOW"  ;;
            tun*|vpn*)      icon="VPN" ; color="$MAGENTA" ;;
            *)              icon="NET" ; color="$SILVER"  ;;
        esac

        printf "  ${BOLD}${YELLOW}  %2d)${RESET}  ${BG_DARK}%b${BOLD}[%s]${RESET}  ${BOLD}${WHITE}%-14s${RESET}  ${GRAY}RX: %-12s  TX: %s${RESET}\n" \
            "$i" "$color" "$icon" "$name" \
            "$(format_total $rx)" \
            "$(format_total $tx)"

        ((i++))
    done < <(awk 'NR>2' /proc/net/dev)

    echo ""
}

# ══════════════════════════════════════════════════════════════
# CHOIX DE L'INTERFACE
# ══════════════════════════════════════════════════════════════

choose_interface() {
    show_banner
    list_interfaces
    line_simple
    echo -e "  ${BOLD}${CYAN}  Entrez le nom de l'interface${RESET}  ${GRAY}(ex: eth0, wlan0, enp3s0)${RESET}"
    echo ""
    printf "  ${BOLD}${GREEN}  ➤  ${RESET}"
    read -r INTERFACE
    echo ""

    if ! grep -q "$INTERFACE:" /proc/net/dev; then
        echo -e "  ${BG_RED}${WHITE}${BOLD}  ERREUR : interface '$INTERFACE' introuvable  ${RESET}"
        echo ""
        list_interfaces
        exit 1
    fi

    # ── clear après validation du choix ──────────────────────
    cls
}

# ══════════════════════════════════════════════════════════════
# SURVEILLANCE EN TEMPS RÉEL
# ══════════════════════════════════════════════════════════════

monitor_live() {
    local iface="$1"

    # Affichage de la structure fixe
    show_banner
    show_proc_table "$iface"
    line_double

    echo ""
    echo -e "  ${BG_MAGENTA}${WHITE}${BOLD}   SURVEILLANCE EN DIRECT  ──  Interface : ${iface}   ${RESET}"
    echo -e "  ${GRAY}  Appuyez sur Ctrl+C pour quitter${RESET}"
    echo ""

    # En-tête des colonnes (fixe)
    printf "  ${BOLD}${CYAN}  %-21s  %-16s  %-16s  %-12s  %-12s${RESET}\n" \
        "Horodatage" "↓ Reçu" "↑ Envoyé" "RX cumulé" "TX cumulé"
    line_simple

    local rx_total=0
    local tx_total=0

    # On cache le curseur pour un rendu plus propre
    tput civis
    trap "tput cnorm; echo -e '\n'; exit" INT TERM

    while true; do
        read -r rx1 tx1 <<< "$(get_bytes "$iface")"
        sleep 1
        read -r rx2 tx2 <<< "$(get_bytes "$iface")"

        local rx_rate=$(( rx2 - rx1 ))
        local tx_rate=$(( tx2 - tx1 ))
        rx_total=$(( rx_total + rx_rate ))
        tx_total=$(( tx_total + tx_rate ))

        # Couleurs dynamiques
        local rx_color="$GREEN"
        local tx_color="$CYAN"
        [ "$rx_rate" -ge 1048576  ] && rx_color="$YELLOW"
        [ "$rx_rate" -ge 10485760 ] && rx_color="$RED"
        [ "$tx_rate" -ge 1048576  ] && tx_color="$ORANGE"
        [ "$tx_rate" -ge 10485760 ] && tx_color="$RED"

        printf "\r  ${GRAY}  %-21s${RESET}  ${rx_color}${BOLD}↓ %-14s${RESET}  ${tx_color}${BOLD}↑ %-14s${RESET}  ${SILVER}%-12s${RESET}  ${SILVER}%-12s${RESET}          " \
            "$(date '+%Y-%m-%d %H:%M:%S')" \
            "$(format_bytes $rx_rate)" \
            "$(format_bytes $tx_rate)" \
            "$(format_total $rx_total)" \
            "$(format_total $tx_total)"

        # Log en arrière-plan (sans affecter l'affichage)
        echo "$(date '+%Y-%m-%d %H:%M:%S'),$iface,$rx_rate,$tx_rate" >> "$LOG_FILE"
    done
}

# ══════════════════════════════════════════════════════════════
# RAPPORT DE CONSOMMATION
# ══════════════════════════════════════════════════════════════

generate_report() {
    local since="$1"

    cls
    show_banner

    if [ ! -f "$LOG_FILE" ]; then
        echo -e "  ${BG_RED}${WHITE}${BOLD}  Aucun log trouvé : $LOG_FILE  ${RESET}"
        echo -e "  ${GRAY}  Lance d'abord le moniteur pour enregistrer du trafic.${RESET}"
        echo ""
        exit 1
    fi

    local filter_date
    if [ "$since" = "yesterday" ]; then
        filter_date=$(date -d "yesterday" '+%Y-%m-%d')
    else
        filter_date="$since"
    fi

    echo -e "  ${BG_BLUE}${WHITE}${BOLD}   RAPPORT DE CONSOMMATION  ──  ${filter_date}   ${RESET}"
    echo ""
    line_double

    awk -F',' -v date="$filter_date" \
        -v c="\033[96m" -v g="\033[92m" -v y="\033[93m" \
        -v o="\033[38;5;208m" -v gr="\033[90m" \
        -v b="\033[1m" -v rs="\033[0m" '
    $1 ~ date {
        rx[$2] += $3
        tx[$2] += $4
        lines[$2]++
    }
    END {
        found = 0
        for (i in rx) {
            found = 1
            rx_mb = rx[i] / 1048576
            tx_mb = tx[i] / 1048576
            to_mb = (rx[i] + tx[i]) / 1048576
            printf "\n"
            printf "  "c b"  ┌── Interface : %s\n"rs, i
            printf "  "g  "  │  ↓ Reçu     : %8.2f MB\n"rs, rx_mb
            printf "  "y  "  │  ↑ Envoyé   : %8.2f MB\n"rs, tx_mb
            printf "  "o  "  │  ∑ Total    : %8.2f MB\n"rs, to_mb
            printf "  "c  "  └────────────────────────────────────\n"rs
        }
        if (!found) {
            printf "\n  "gr"  Aucune donnée trouvée pour cette date.\n"rs
        }
    }
    ' "$LOG_FILE"

    echo ""
    line_double
    echo ""
}

# ══════════════════════════════════════════════════════════════
# POINT D'ENTRÉE — gestion des arguments
# ══════════════════════════════════════════════════════════════

REPORT=false
SINCE=""
INTERFACE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --report)    REPORT=true    ; shift   ;;
        --since)     SINCE="$2"     ; shift 2 ;;
        --interface) INTERFACE="$2" ; shift 2 ;;
        -h|--help)
            show_banner
            echo -e "  ${CYAN}  Usage :${RESET}"
            echo -e "  ${WHITE}    ./bandwidth.sh${RESET}                             ${GRAY}→ mode interactif${RESET}"
            echo -e "  ${WHITE}    ./bandwidth.sh --interface eth0${RESET}            ${GRAY}→ interface directe${RESET}"
            echo -e "  ${WHITE}    ./bandwidth.sh --report${RESET}                    ${GRAY}→ rapport d'hier${RESET}"
            echo -e "  ${WHITE}    ./bandwidth.sh --report --since 2025-04-03${RESET} ${GRAY}→ date précise${RESET}"
            echo ""
            exit 0 ;;
        *)
            echo -e "  ${RED}  Argument inconnu : $1${RESET}"
            exit 1 ;;
    esac
done

# ── Mode rapport ───────────────────────────────────────────────
if [ "$REPORT" = true ]; then
    [ -z "$SINCE" ] && SINCE="yesterday"
    generate_report "$SINCE"
    exit 0
fi

# ── Mode surveillance ──────────────────────────────────────────
if [ -z "$INTERFACE" ]; then
    choose_interface
else
    if ! grep -q "$INTERFACE:" /proc/net/dev; then
        show_banner
        echo -e "  ${BG_RED}${WHITE}${BOLD}  ERREUR : interface '$INTERFACE' introuvable  ${RESET}"
        echo ""
        list_interfaces
        exit 1
    fi
    cls
fi

monitor_live "$INTERFACE"
