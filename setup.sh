#!/bin/bash
set -e

echo "=== Jodia Wi-Fi Captive Portal Setup ==="
read -p "Enter WAN interface (CanalBox internet, e.g. wlan0): " WAN_IF
read -p "Enter LAN interface (Huawei JODIA SPOT AP, e.g. enp3s0 or eth1): " LAN_IF

if command -v pacman &>/dev/null; then
  sudo pacman -S --needed --noconfirm go nodejs npm dnsmasq iptables-nft base-devel git python
  yay -S --noconfirm nodogsplash
elif command -v apt &>/dev/null; then
  sudo apt update
  sudo apt install -y golang nodejs npm dnsmasq iptables git build-essential libmicrohttpd-dev libjansson-dev libnftables-dev python3
  if ! command -v nodogsplash &>/dev/null; then
    cd /tmp && rm -rf nodogsplash
    GH="github.com"
    git clone "https://${GH}/nodogsplash/nodogsplash.git"
    cd nodogsplash && make && sudo make install
  fi
fi

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$DIR/backend" && go mod tidy && go build -o ../voucher_server .
cd "$DIR/frontend-admin" && npm install && npm run build

sudo mkdir -p /opt/openlink/data
sudo cp -r "$DIR/voucher_server" "$DIR/frontend" "$DIR/scripts" /opt/openlink/
sudo chmod +x /opt/openlink/voucher_server /opt/openlink/scripts/*.sh

if [ ! -f /opt/openlink/data/settings.json ]; then
  sudo tee /opt/openlink/data/settings.json > /dev/null <<JSON
{
  "admin_password": "openlinkadmin",
  "currency": "UGX "
}
JSON
fi

sudo tee /etc/dnsmasq.d/openlink.conf > /dev/null <<DNS
interface=$LAN_IF
bind-interfaces
dhcp-range=10.10.0.10,10.10.0.250,255.255.255.0,12h
dhcp-option=3,10.10.0.1
dhcp-option=6,8.8.8.8,1.1.1.1
DNS

sudo tee /etc/nodogsplash/nodogsplash.conf > /dev/null <<NDS
GatewayInterface $LAN_IF
GatewayAddress 10.10.0.1
GatewayPort 2050
MaxClients 250
AuthIdleTimeout 480
PreauthIdleTimeout 30
BinAuth /opt/openlink/scripts/binauth.sh
WebRoot /opt/openlink/frontend
NDS

[ -f /opt/openlink/scripts/start-hotspot.sh ] && sudo sed -i "s/eth1/$LAN_IF/g; s/eth0/$WAN_IF/g" /opt/openlink/scripts/start-hotspot.sh

if pidof systemd &>/dev/null; then
  sudo tee /etc/systemd/system/openlink-voucher.service > /dev/null <<SVC
[Unit]
Description=Jodia Wi-Fi Voucher Server
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/openlink
ExecStart=/opt/openlink/voucher_server
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
SVC
  sudo systemctl daemon-reload
  sudo systemctl enable --now openlink-voucher
fi

echo "=== Setup Complete! Run 'sudo /opt/openlink/scripts/start-hotspot.sh' to start JODIA SPOT. ==="
