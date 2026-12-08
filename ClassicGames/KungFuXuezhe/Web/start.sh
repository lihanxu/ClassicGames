#!/bin/bash
cd "$(dirname "$0")"
PORT="${1:-8765}"

lan_ip() {
  local ip=""
  if command -v ip >/dev/null 2>&1; then
    ip=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="src") {print $(i+1); exit}}')
  fi
  if [ -z "$ip" ] && command -v ipconfig >/dev/null 2>&1; then
    ip=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null)
  fi
  if [ -z "$ip" ]; then
    ip=$(hostname -I 2>/dev/null | awk '{print $1}')
  fi
  if [ -z "$ip" ]; then
    ip=$(ifconfig 2>/dev/null | awk '/inet / && $2 !~ /^127\./ {print $2; exit}')
  fi
  printf '%s' "$ip"
}

IP="$(lan_ip)"
echo "本机打开： http://127.0.0.1:${PORT}/"
if [ -n "$IP" ]; then
  echo "手机同一 Wi-Fi 打开： http://${IP}:${PORT}/"
else
  echo "手机同一 Wi-Fi 打开： http://<电脑局域网IP>:${PORT}/"
fi
echo "（建议用 Safari，横屏玩；分享里可「添加到主屏幕」。这还不是 App Store 安装包。）"
python3 -m http.server "$PORT" --bind 0.0.0.0
