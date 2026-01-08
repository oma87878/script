#!/bin/bash

# Farbcodes für die Ausgabe
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}====================================================${NC}"
echo -e "${YELLOW}   macOS Drucker-Wiederherstellung nach Upgrade     ${NC}"
echo -e "${YELLOW}====================================================${NC}"
echo ""
echo "Dieses Skript stellt gelöschte Drucker wieder her, indem es eine"
echo "Sicherung der printers.conf aus /etc/cups/ wiederherstellt."
echo ""
echo -e "${RED}ACHTUNG:${NC}"
echo "1. Die Ausführung erfolgt auf EIGENES RISIKO."
echo "2. Das Skript stellt den Zustand VOR dem Upgrade wieder her."
echo "3. Drucker, die NACH dem Upgrade neu hinzugefügt wurden, gehen verloren."
echo ""

# Bestätigung abfragen
read -p "Möchtest du fortfahren? (y/n): " confirm
if [[ $confirm != [yY] && $confirm != [jJ] ]]; then
    echo -e "${RED}Abbruch durch Benutzer.${NC}"
    exit 1
fi

echo -e "${GREEN}Starte Wiederherstellung... Passwort erforderlich.${NC}"

# 1. In das Verzeichnis wechseln
cd /etc/cups || { echo -e "${RED}Fehler: Verzeichnis /etc/cups nicht gefunden.${NC}"; exit 1; }

# 2. Suche nach Backup-Dateien
TARGET_FILE="printers.conf.pre-update"
FINAL_FILE="printers.conf"

if [ ! -f "$TARGET_FILE" ]; then
    echo -e "${YELLOW}Standarddatei '$TARGET_FILE' nicht gefunden.${NC}"
    echo "Suche nach Alternativen in /etc/cups/..."
    
    # Finde Dateien die mit printers.conf anfangen aber nicht die aktive oder .bak sind
    options=($(ls printers.conf* | grep -v "printers.conf$" | grep -v ".bak$"))
    
    if [ ${#options[@]} -eq 0 ]; then
        echo -e "${RED}Keine Backup-Dateien gefunden! Abbruch.${NC}"
        exit 1
    fi

    echo "Folgende mögliche Backups wurden gefunden:"
    select opt in "${options[@]}" "Abbrechen"; do
        if [ "$opt" == "Abbrechen" ]; then
            exit 1
        elif [ -n "$opt" ]; then
            TARGET_FILE=$opt
            break
        else
            echo "Ungültige Wahl."
        fi
    done
fi

echo -e "${GREEN}Verwende: $TARGET_FILE${NC}"

# 3. CUPS stoppen
sudo launchctl stop org.cups.cupsd

# 4. Aktuelle Datei sichern (falls vorhanden)
if [ -f "$FINAL_FILE" ]; then
    sudo mv "$FINAL_FILE" "${FINAL_FILE}.bak_$(date +%Y%m%d_%H%M%S)"
fi

# 5. Backup wiederherstellen
sudo cp "$TARGET_FILE" "$FINAL_FILE"

if [ $? -eq 0 ]; then
    # 6. CUPS wieder starten
    sudo launchctl start org.cups.cupsd
    
    # 7. Webinterface aktivieren
    sudo cupsctl WebInterface=yes
    
    echo -e "${GREEN}====================================================${NC}"
    echo -e "${GREEN}ERFOLG: Drucker-Konfiguration wurde wiederhergestellt.${NC}"
    echo -e "${GREEN}CUPS Web-Interface wurde unter http://localhost:631 aktiviert.${NC}"
    echo -e "${GREEN}Bitte prüfe deine Drucker in den Systemeinstellungen.${NC}"
    echo -e "${GREEN}====================================================${NC}"
else
    echo -e "${RED}FEHLER: Datei konnte nicht kopiert werden.${NC}"
    exit 1
fi
