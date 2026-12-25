#!/bin/sh

# This program is for greetings of good morning, good afternoon etc based on time.

HOUR=$(date +%H)

if [[ $HOUR < 12 ]]
then
	echo "Good morning"
elif [[ $HOUR < 17 ]]
then
	echo "Good afternoon"
else
	echo "Good evening"
fi

