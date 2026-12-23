#!/bin/bash

# Récupération automatique du nom d'utilisateur Linux
USERPATH="/home/$USER/Games/star-citizen/drive_c/Program Files/Roberts Space Industries/StarCitizen"

LIVE_DIR="$USERPATH/LIVE"
PTU_DIR="$USERPATH/PTU"
TECH_PREVIEW_DIR="$USERPATH/TECH-PREVIEW"
HOTFIX_DIR="$USERPATH/HOTFIX"

# URL du fichier global.ini mise à jour (dépôt Scefra)
TRANSLATION_URL="https://raw.githubusercontent.com/SPEED0U/Scefra/main/french_(france)/global.ini"
DISCORD_URL="https://discord.com/invite/c3CSTa7SAF"

show_menu() {
    clear
    echo "=========================================="
    echo "   Traduction Star Citizen - SCEFRA"
    echo "   Discord : $DISCORD_URL"
    echo "=========================================="
    echo "Menu :"
    echo "1. Traduire la version LIVE"
    echo "2. Traduire la version PTU"
    echo "3. Traduire la version TECH-PREVIEW"
    echo "4. Traduire la version HOTFIX"
    echo "5. Récupérer le fichier de traduction dans le dossier StarCitizen"
    echo "6. Rejoindre le Discord Scefra Community"
    echo "0. Quitter"
    echo "=========================================="
}

convert_to_utf8_bom() {
    local filepath="$1"
    if ! command -v iconv &> /dev/null; then
        echo "Erreur : iconv non installé, impossible de convertir en UTF-8 BOM."
        return 1
    fi
    local tmpfile="${filepath}.tmp"
    # Ajout du BOM EF BB BF hex au début du fichier
    echo -ne '\xEF\xBB\xBF' > "$tmpfile"
    if ! iconv -f UTF-8 -t UTF-8 "$filepath" >> "$tmpfile"; then
        echo "Erreur lors de la conversion avec iconv."
        rm -f "$tmpfile"
        return 1
    fi
    mv "$tmpfile" "$filepath"
    echo "Conversion UTF-8 avec BOM effectuée sur $filepath"
    return 0
}

download_translation() {
    local dest_path="$1"
    local temp_download="${dest_path}.download"

    echo "Téléchargement en cours..."
    # -f échoue proprement sur erreur HTTP (ex: 404), -sSL suit les redirections silencieusement
    if ! curl -fsSL "$TRANSLATION_URL" -o "$temp_download"; then
        echo "Erreur : Échec du téléchargement (vérifiez votre connexion internet ou l'URL)."
        rm -f "$temp_download"
        return 1
    fi

    # Vérification que le fichier téléchargé n'est pas vide
    if [ ! -s "$temp_download" ]; then
        echo "Erreur : Le fichier téléchargé est vide. Le fichier existant n'a pas été modifié."
        rm -f "$temp_download"
        return 1
    fi

    # Conversion UTF-8 BOM sur le fichier temporaire avant de remplacer l'ancien
    if ! convert_to_utf8_bom "$temp_download"; then
        rm -f "$temp_download"
        return 1
    fi

    # Tout est valide : on remplace le fichier final en toute sécurité
    mv "$temp_download" "$dest_path"
    return 0
}

# Crée ou met à jour user.cfg sans supprimer les réglages existants
update_user_cfg() {
    local cfg="$1/user.cfg"

    if [ ! -f "$cfg" ]; then
        echo "Création du fichier user.cfg dans $1"
        printf 'g_language = french_(france)\ng_languageAudio = english\n' > "$cfg"
        return
    fi

    echo "user.cfg existant détecté : mise à jour des lignes de langue uniquement."
    cp "$cfg" "${cfg}.bak"

    local pair key val
    for pair in "g_language=french_(france)" "g_languageAudio=english"; do
        key="${pair%%=*}"
        val="${pair#*=}"
        if grep -qE "^[[:space:]]*${key}[[:space:]]*=" "$cfg"; then
            sed -i -E "s|^[[:space:]]*${key}[[:space:]]*=.*|${key} = ${val}|" "$cfg"
        else
            # Ajoute un retour à la ligne si le fichier ne se termine pas par un
            [ -n "$(tail -c1 "$cfg")" ] && echo >> "$cfg"
            echo "${key} = ${val}" >> "$cfg"
        fi
    done
    echo "user.cfg mis à jour (sauvegarde : user.cfg.bak)."
}

set_language() {
    local target_dir="$1"

    if [ ! -d "$target_dir" ]; then
        echo "Je ne trouve pas la version ciblée ($target_dir). Veuillez vérifier que le dossier existe."
        read -p "Appuyez sur Entrée pour continuer..."
        return
    fi

    local localization_dir="$target_dir/data/Localization/french_(france)"
    if [ ! -d "$localization_dir" ]; then
        echo "Création du dossier de localisation $localization_dir"
        mkdir -p "$localization_dir"
    fi

    local output_path="$localization_dir/global.ini"

    if download_translation "$output_path"; then
        update_user_cfg "$target_dir"
        echo "Installation du dernier fichier de traduction terminée avec succès."
    else
        echo "L'installation a été annulée suite à une erreur de téléchargement."
    fi

    read -p "Appuyez sur Entrée pour continuer..."
}

open_discord() {
    echo "Lien Discord Scefra Community : $DISCORD_URL"
    if command -v xdg-open &> /dev/null; then
        xdg-open "$DISCORD_URL" &> /dev/null &
        echo "Ouverture dans votre navigateur..."
    else
        echo "Copiez le lien ci-dessus pour l'ouvrir dans votre navigateur."
    fi
    read -p "Appuyez sur Entrée pour continuer..."
}

while true; do
    show_menu
    read -p "Choisissez une option: " choice
    case $choice in
        1)
            set_language "$LIVE_DIR"
            ;;
        2)
            set_language "$PTU_DIR"
            ;;
        3)
            set_language "$TECH_PREVIEW_DIR"
            ;;
        4)
            set_language "$HOTFIX_DIR"
            ;;
        5)
            output_path="$USERPATH/global.ini"
            if download_translation "$output_path"; then
                echo "Récupération terminée dans $output_path."
            else
                echo "La récupération a échoué."
            fi
            read -p "Appuyez sur Entrée pour continuer..."
            ;;
        6)
            open_discord
            ;;
        0)
            exit 0
            ;;
        *)
            echo "Choix invalide. Veuillez choisir une option valide."
            read -p "Appuyez sur Entrée pour continuer..."
            ;;
    esac
done
