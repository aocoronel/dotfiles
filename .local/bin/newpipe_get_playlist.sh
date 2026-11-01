#!/usr/bin/env bash

FILE=${1:-$PWD}
ID=${2:-1}

main() {
  sqlite3 "$FILE/newpipe.db" "select url from streams
where uid in
  (select stream_id from playlist_stream_join where playlist_id = $ID)
order by
  (select join_index from playlist_stream_join where stream_id = uid and playlist_id = $ID);" >playlists.txt
}

id() {
  sqlite3 "$FILE/newpipe.db" "select * from playlists;"
}

case "$1" in
id)
  id
  exit 0
  ;;
esac

main
