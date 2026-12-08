#!/bin/bash
# Simple weather display without emojis
city="Nairobi"  # Change to your city
weather=$(curl -s --max-time 10 "wttr.in/$city?format=%t" 2>/dev/null | tr -d '\n')
# only accept a short temperature like "+22°C" (wttr.in sometimes returns error pages)
if [[ "$weather" =~ ^[+-]?[0-9]+°[CF]$ ]]; then
    echo "$weather"
else
    echo "N/A"
fi
