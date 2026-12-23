#!/usr/bin/env bash
# Serve this vault folder locally and open the projects dashboard.
# The dashboard reads projects.md, the hub files and activity/ over HTTP,
# so it needs a local server rather than opening the HTML file directly.
# Stop the server with Ctrl-C.
cd "$(dirname "$0")" || exit 1
if grep -q '<html lang="es">' projects-dashboard.html 2>/dev/null; then
  need_python="se necesita python3 para abrir el panel"
  no_port="no hay ningún puerto libre entre 8765 y 8770"
  running="Panel disponible en"; stop="Ctrl-C para detenerlo"
else
  need_python="python3 is required to serve the dashboard"
  no_port="no free port between 8765 and 8770"
  running="Dashboard running at"; stop="Ctrl-C to stop"
fi
command -v python3 >/dev/null || { echo "$need_python" >&2; exit 1; }

port=""
for p in 8765 8766 8767 8768 8769 8770; do
  if python3 -c "import socket,sys; s=socket.socket(); s.bind(('127.0.0.1', $p)); s.close()" 2>/dev/null; then
    port=$p; break
  fi
done
[ -n "$port" ] || { echo "$no_port" >&2; exit 1; }

url="http://127.0.0.1:$port/projects-dashboard.html"
python3 -m http.server "$port" --bind 127.0.0.1 >/dev/null 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null' EXIT INT TERM
sleep 0.5
if command -v open >/dev/null; then open "$url"
elif command -v xdg-open >/dev/null; then xdg-open "$url" >/dev/null 2>&1
fi
echo "$running $url ($stop)"
wait "$server"
