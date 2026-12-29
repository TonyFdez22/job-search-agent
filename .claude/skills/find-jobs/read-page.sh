#!/usr/bin/env bash
# Prints the text of a web page, with one line per link: [address] text, followed by any
# JSON-LD blocks the page has. It leaves out notices such as "You must enable JavaScript", because
# pages that can be read without it also have them, hidden.
# Usage: bash read-page.sh <url>
# Prints an error and exits with code 1 if the site refuses the request. Do not try to get
# around that.
set -u
page=$(mktemp)
trap 'rm -f "$page"' EXIT

code=$(curl -sL --compressed -m 40 -o "$page" -w '%{http_code}' -- "$1")
if [ "$code" != "200" ]; then
  echo "Could not read $1 (HTTP $code)" >&2
  exit 1
fi

tr '\n' ' ' < "$page" \
  | sed -e 's/<script/\n&/g; s/<\/script>/&\n/g; s/<style/\n&/g; s/<\/style>/&\n/g' \
  | grep -vE '^<(script|style)' \
  | sed -E 's/<a [^>]*href="([^"]*)"[^>]*>/\n[\1] /g; s/((you|please)[a-z ]* )?enable javascript to [^<.]*\.?//Ig; s/<[^>]*>/ /g; s/[ \t]+/ /g' \
  | grep -vE '^ *$'

# Some sites (such as Workday) put the whole offer only in a JSON-LD block, which the text above
# drops with the other scripts. Print those blocks too, one per line.
ld=$(tr '\n' ' ' < "$page" \
  | sed -e 's/<script[^>]*application\/ld+json[^>]*>/\n@@JSON-LD@@/g; s/<\/script>/\n/g' \
  | grep '^@@JSON-LD@@' \
  | sed -E 's/^@@JSON-LD@@//; s/[ \t]+/ /g')
if [ -n "$ld" ]; then
  echo "--- Structured data (JSON-LD) ---"
  echo "$ld"
fi
