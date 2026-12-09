#!/bin/bash

if systemctl cat "$1" > /dev/null 2>&1; then
	echo "Serviciul exista"
else
	echo "Serviciul nu exista"
	exit 1
fi

if systemctl is-active --quiet "$1"; then
	echo "Serviciul $1 ruleaza"
else
	echo "Serviciul $1 nu ruleaza"
fi


