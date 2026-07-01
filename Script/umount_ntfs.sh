#!/bin/bash
lsblk

read -p "Entrez le disk a demonter : " disk

sudo umount /dev/$disk