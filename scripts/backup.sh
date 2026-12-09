#!/bin/bash

SRC="$HOME/ziua1"
DEST="$HOME/backups"
DATA=$(date +%Y-%m-%d_%H-%M)

mkdir -p "$DEST"
tar -czf "$DEST/backup_$DATA.tar.gz" "$SRC"
echo "Backup creat: $DEST/backup_$DATA.tar.gz"

