#!/bin/sh
printf '\033c\033]0;%s\a' Новый игровой проект
base_path="$(dirname "$(realpath "$0")")"
"$base_path/shinobi.x86_64" "$@"
