#!/bin/bash

set -e

echo "======================================"
echo "    PixelPot Installation Script"
echo "======================================"
echo ""

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "Installing from: $PROJECT_DIR"
echo ""

echo "1. Updating system packages..."
sudo apt-get update

echo ""
echo "2. Installing system dependencies..."
sudo apt-get install -y fbi imagemagick python3-pip python3-venv nodejs npm

echo ""
echo "3. Installing Node.js dependencies..."
cd "$PROJECT_DIR/server"
npm install

echo ""
echo "4. Setting up Python virtual environment..."
cd "$PROJECT_DIR/display"
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
deactivate

echo ""
echo "5. Creating uploads directory..."
mkdir -p "$PROJECT_DIR/uploads"
chmod 755 "$PROJECT_DIR/uploads"

echo ""
echo "6. Setting permissions..."
chmod +x "$PROJECT_DIR/display/display.py"
chmod +x "$PROJECT_DIR/scripts/"*.sh

echo ""
echo "7. Configuring framebuffer permissions..."
sudo usermod -a -G video $USER

echo ""
echo "======================================"
echo "    Installation Complete!"
echo "======================================"
echo ""
echo "To start the services manually:"
echo "  Server: cd $PROJECT_DIR/server && npm start"
echo "  Display: cd $PROJECT_DIR/display && source venv/bin/activate && python display.py"
echo ""
echo "To install systemd services (auto-start on boot):"
echo "  Run: sudo $PROJECT_DIR/scripts/install-services.sh"
echo ""
echo "Note: You may need to logout and login again for group changes to take effect."