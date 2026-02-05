#!/bin/bash

for FILE in *; do
  [ -f "$FILE" ] || continue

  EXT="${FILE##*.}"

  if [ "$EXT" = "$FILE" ]; then
    DIR="others"
  else
    DIR="$EXT"
  fi

  mkdir -p "$DIR"
  mv "$FILE" "$DIR/"
done

echo "Files organized successfully!"
