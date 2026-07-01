#!/bin/bash

# name=Alker
# echo hello $name

# parametre
# name=$1
# param2=$2
# echo "$name $param2"

# read with keyboard
# echo Entre ton nom
# read nom
# echo $nom

# array
transport=('train' 'car' 'bus' 'bike')
echo ${transport[@]}
echo "$! code"
unset $transport[0]
echo "$$ pid"
echo ${#transport[@]}
echo "$@ args"

# condition
# count=10

# if [ $count -eq 10 ]
# then
#     echo true
# else
#     echo false
# fi
