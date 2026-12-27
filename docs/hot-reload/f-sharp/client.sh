# A client for the JSON-RPC of FsiX.Daemon, sourced by test.sh. Uses the descriptor 9.
rpc_read() {
  local line length=0 body
  while IFS= read -r -t 120 line <&9; do
    line=${line%$'\r'}
    case $line in
      Content-Length:*) length=${line#*: } ;;
      "") break ;;
    esac
  done
  [ "$length" -gt 0 ] || return 1
  LC_ALL=C IFS= read -r -t 120 -N "$length" body <&9 || return 1
  printf '%s\n' "$body"
}
ID=0
# rpc_eval FILE: evaluates the code of the file with hot reload on; prints the reply.
rpc_eval() {
  local code request reply
  ID=$((ID + 1))
  code=$(sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' "$1" | awk '{printf "%s\\n", $0}')
  request="{\"jsonrpc\":\"2.0\",\"id\":$ID,\"method\":\"eval\",\"params\":{\"code\":\"$code\",\"args\":{\"hotReload\":true}}}"
  printf 'Content-Length: %d\r\n\r\n%s' "$(printf %s "$request" | LC_ALL=C wc -c)" "$request" >&9
  while reply=$(rpc_read); do
    case $reply in *"\"id\":$ID,"* | *"\"id\":$ID}"*) printf '%s\n' "$reply"; return 0 ;; esac
  done
  return 1
}
