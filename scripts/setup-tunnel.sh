#!/bin/bash

set -e

echo "======================================"
echo "    PixelPot Cloudflare Tunnel Setup"
echo "======================================"
echo ""

# Check if cloudflared is installed
if ! command -v cloudflared &> /dev/null; then
    echo "Installing cloudflared..."

    # Detect architecture
    ARCH=$(uname -m)
    if [ "$ARCH" = "armv7l" ] || [ "$ARCH" = "armv6l" ]; then
        DEB_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm.deb"
    elif [ "$ARCH" = "aarch64" ]; then
        DEB_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-arm64.deb"
    else
        DEB_URL="https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64.deb"
    fi

    curl -L $DEB_URL -o /tmp/cloudflared.deb
    sudo dpkg -i /tmp/cloudflared.deb
    rm /tmp/cloudflared.deb
    echo "cloudflared installed successfully"
else
    echo "cloudflared is already installed"
fi

echo ""
echo "Setting up Cloudflare tunnel..."
echo ""

# Check if tunnel already exists
if [ -f ~/.cloudflared/cert.pem ]; then
    echo "Cloudflare certificate found."
else
    echo "Please authenticate with Cloudflare:"
    cloudflared tunnel login
fi

# Check if tunnel already exists
if cloudflared tunnel list | grep -q "pixelpot"; then
    echo "Tunnel 'pixelpot' already exists"
    TUNNEL_ID=$(cloudflared tunnel list | grep pixelpot | awk '{print $1}')
else
    echo "Creating new tunnel 'pixelpot'..."
    cloudflared tunnel create pixelpot
    TUNNEL_ID=$(cloudflared tunnel list | grep pixelpot | awk '{print $1}')
fi

echo "Tunnel ID: $TUNNEL_ID"

# Create config file
CONFIG_FILE="$HOME/.cloudflared/config.yml"
echo ""
echo "Creating tunnel configuration..."

cat > $CONFIG_FILE << EOF
tunnel: $TUNNEL_ID
credentials-file: $HOME/.cloudflared/$TUNNEL_ID.json

ingress:
  - hostname: pixelpot.YOURDOMAIN.com
    service: http://localhost:3000
  - service: http_status:404
EOF

echo "Configuration created at: $CONFIG_FILE"
echo ""
echo "======================================"
echo "    IMPORTANT: Next Steps"
echo "======================================"
echo ""
echo "1. Edit the config file to set your domain:"
echo "   nano $CONFIG_FILE"
echo "   Replace 'pixelpot.YOURDOMAIN.com' with your actual domain"
echo ""
echo "2. Route DNS to your tunnel:"
echo "   cloudflared tunnel route dns pixelpot pixelpot.yourdomain.com"
echo ""
echo "3. Test the tunnel manually:"
echo "   cloudflared tunnel run pixelpot"
echo ""
echo "4. Install as a service (auto-start):"
echo "   sudo ./install-services.sh --with-tunnel"
echo ""
echo "Or run all services including tunnel:"
echo "   sudo systemctl start pixelpot-tunnel"