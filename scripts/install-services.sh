#!/bin/bash

set -e

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
WITH_TUNNEL=false

# Check for --with-tunnel flag
if [ "$1" = "--with-tunnel" ]; then
    WITH_TUNNEL=true
fi

echo "Installing PixelPot systemd services..."
echo ""

echo "1. Updating service files with correct paths..."
sed -i "s|/home/pi/pixelpot|$PROJECT_DIR|g" "$SCRIPT_DIR/pixelpot-server.service"
sed -i "s|/home/pi/pixelpot|$PROJECT_DIR|g" "$SCRIPT_DIR/pixelpot-display.service"

if [ "$WITH_TUNNEL" = true ]; then
    sed -i "s|User=pi|User=$USER|g" "$SCRIPT_DIR/pixelpot-tunnel.service"
fi

if [ "$USER" != "pi" ]; then
    echo "   Updating service user to: $USER"
    sed -i "s|User=pi|User=$USER|g" "$SCRIPT_DIR/pixelpot-server.service"
    sed -i "s|User=pi|User=$USER|g" "$SCRIPT_DIR/pixelpot-display.service"
    if [ "$WITH_TUNNEL" = true ]; then
        sed -i "s|User=pi|User=$USER|g" "$SCRIPT_DIR/pixelpot-tunnel.service"
    fi
fi

echo ""
echo "2. Copying service files to systemd..."
sudo cp "$SCRIPT_DIR/pixelpot-server.service" /etc/systemd/system/
sudo cp "$SCRIPT_DIR/pixelpot-display.service" /etc/systemd/system/

if [ "$WITH_TUNNEL" = true ]; then
    if [ -f ~/.cloudflared/config.yml ]; then
        echo "   Including Cloudflare tunnel service..."
        sudo cp "$SCRIPT_DIR/pixelpot-tunnel.service" /etc/systemd/system/
    else
        echo "   Warning: Cloudflare tunnel not configured. Run ./setup-tunnel.sh first"
        WITH_TUNNEL=false
    fi
fi

echo ""
echo "3. Creating log files..."
sudo touch /var/log/pixelpot-server.log
sudo touch /var/log/pixelpot-display.log
sudo chown $USER:$USER /var/log/pixelpot-*.log

if [ "$WITH_TUNNEL" = true ]; then
    sudo touch /var/log/pixelpot-tunnel.log
    sudo chown $USER:$USER /var/log/pixelpot-tunnel.log
fi

echo ""
echo "4. Reloading systemd daemon..."
sudo systemctl daemon-reload

echo ""
echo "5. Enabling services..."
sudo systemctl enable pixelpot-server.service
sudo systemctl enable pixelpot-display.service

if [ "$WITH_TUNNEL" = true ]; then
    sudo systemctl enable pixelpot-tunnel.service
fi

echo ""
echo "6. Starting services..."
sudo systemctl start pixelpot-server.service
sleep 3
sudo systemctl start pixelpot-display.service

if [ "$WITH_TUNNEL" = true ]; then
    sleep 2
    sudo systemctl start pixelpot-tunnel.service
fi

echo ""
echo "======================================"
echo "    Services Installed!"
echo "======================================"
echo ""
echo "Check status:"
echo "  sudo systemctl status pixelpot-server"
echo "  sudo systemctl status pixelpot-display"
if [ "$WITH_TUNNEL" = true ]; then
    echo "  sudo systemctl status pixelpot-tunnel"
fi
echo ""
echo "View logs:"
echo "  sudo journalctl -u pixelpot-server -f"
echo "  sudo journalctl -u pixelpot-display -f"
if [ "$WITH_TUNNEL" = true ]; then
    echo "  sudo journalctl -u pixelpot-tunnel -f"
fi
echo ""
echo "Stop services:"
echo "  sudo systemctl stop pixelpot-server pixelpot-display"
if [ "$WITH_TUNNEL" = true ]; then
    echo "  sudo systemctl stop pixelpot-tunnel"
fi
echo ""
echo "Restart services:"
echo "  sudo systemctl restart pixelpot-server pixelpot-display"
if [ "$WITH_TUNNEL" = true ]; then
    echo "  sudo systemctl restart pixelpot-tunnel"
fi
echo ""
if [ "$WITH_TUNNEL" = true ]; then
    echo "Your PixelPot is now accessible via your Cloudflare tunnel!"
else
    echo "To set up Cloudflare tunnel for external access:"
    echo "  1. Run: ./setup-tunnel.sh"
    echo "  2. Configure your domain"
    echo "  3. Run: sudo ./install-services.sh --with-tunnel"
fi