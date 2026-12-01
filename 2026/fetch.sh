#!/bin/bash
year=2026

if [ -z "$1" ]; then
    # Ask for the day
    read -p "Enter the day: " day
else
    day=$1
fi

day=$(printf "%02d" $day)
cookie=$(cat .env)

mkdir -p day$day

cp -r template/* day$day/
code=$(curl -sS -o day$day/input.txt -w '%{http_code}' https://adventofcode.com/$year/day/$((10#$day))/input -H "cookie: session=$cookie")
if [ "$code" != "200" ] || grep -q "Please log in" day$day/input.txt; then
    echo "Error: could not fetch the input for day $day (HTTP $code)." >&2
    echo "Check that the session cookie in .env is valid." >&2
    rm -f day$day/input.txt
    exit 1
fi
sed -i "s/{day_number}/$day/g" day$day/Makefile

echo "Done."
