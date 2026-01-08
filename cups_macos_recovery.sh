#!/bin/bash

# Farbcodes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' 

echo -e "${YELLOW}====================================================${NC}"
echo -e "${YELLOW}   macOS Drucker-Wiederherstellung Tool             ${NC}"
echo -e "${YELLOW}====================================================${NC}"
echo ""
echo "Dieses Skript stellt Ihre Drucker nach einem macOS Upgrade wieder her."
echo ""
echo -e "${RED}WICHTIGER HINWEIS:${NC}"
echo "1. Die Ausführung erfolgt auf EIGENE GEFAHR."
echo "2. Das Skript ersetzt die aktuelle Druckerkonfiguration durch ein Backup."
echo "3. Neue Drucker, die nach dem Upgrade erstellt wurden, werden entfernt."
echo ""

read -p "Bestätigen Sie mit 'y' um fortzufahren: " confirm
if [[ $confirm != [yY] ]]; then
    echo -e "${RED}Abbruch.${NC}"
    exit 1
fi

# In das Verzeichnis wechseln
cd /etc/cups || { echo -e "${RED}Fehler: /etc/cups nicht gefunden.${NC}"; exit 1; }

# Suche nach der Quelldatei
TARGET_FILE="printers.conf.pre-update"
FINAL_FILE="printers.conf"

if [ ! -f "$TARGET_FILE" ]; then
    echo -e "${YELLOW}Standard-Backup '$TARGET_FILE' wurde nicht gefunden.${NC}"
    echo "Suche nach ähnlichen Dateien..."
    
    # Listet alle printers.conf Varianten auf, außer der aktiven und der .bak
    options=($(ls printers.conf* | grep -v "printers.conf$" | grep -v ".bak$"))
    
    if [ ${#options[@]} -eq 0 ]; then
        echo -e "${RED}Keine passenden Sicherungsdateien gefunden!${NC}"
        exit 1
    fi

    echo "Welche dieser Dateien soll als Vorlage dienen?"
    select opt in "${options[@]}" "Abbrechen"; do
        if [ "$opt" == "Abbrechen" ]; then exit 1;
        elif [ -n "$opt" ]; then
            TARGET_FILE=$opt
            break
        else
            echo "Ungültige Auswahl."
        fi
    done
fi

echo -e "${GREEN}Verwende Datei: $TARGET_FILE${NC}"

# --- EXECUTION ---

# 1. CUPS stoppen
echo "Stoppe CUPS Dienst..."
sudo launchctl stop org.cups.cupsd

# 2. Aktuelle printers.conf sichern (Move zu .bak)
if [ -f "$FINAL_FILE" ]; then
    echo "Sichere aktuelle Konfiguration..."
    sudo mv "$FINAL_FILE" "${FINAL_FILE}.bak"
fi

# 3. Backup-Datei als neue printers.conf einsetzen (Copy)
echo "Stelle Drucker-Konfiguration wieder her..."
sudo cp "$TARGET_FILE" "$FINAL_FILE"

if [ $? -eq 0 ]; then
    # 4. CUPS wieder starten
    sudo launchctl start org.cups.cupsd
    # 5. Web Interface zur Kontrolle aktivieren
    sudo cupsctl WebInterface=yes
    
    echo -e "${GREEN}----------------------------------------------------${NC}"
    echo -e "${GREEN}ERFOLGREICH WIEDERHERGESTELLT!${NC}"
    echo -e "${GREEN}Die Datei $TARGET_FILE wurde zu $FINAL_FILE.${NC}"
    echo -e "${GREEN}Sie können die Drucker unter http://localhost:631 prüfen.${NC}"
    echo -e "${GREEN}----------------------------------------------------${NC}"
else
    echo -e "${RED}Fehler beim Kopieren der Datei.${NC}"
    exit 1
fi
