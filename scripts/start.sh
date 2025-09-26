#!/bin/bash

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "Starting PixelPot services..."

echo "Starting web server..."
cd "$PROJECT_DIR/server"
npm start &
SERVER_PID=$!

sleep 3

echo "Starting display service..."
cd "$PROJECT_DIR/display"
source venv/bin/activate
python display.py &
DISPLAY_PID=$!

echo ""
echo "======================================"
echo "    PixelPot is running!"
echo "======================================"
echo ""
echo "Web interface: http://$(hostname -I | awk '{print $1}'):3000"
echo "Server PID: $SERVER_PID"
echo "Display PID: $DISPLAY_PID"
echo ""
echo "Press Ctrl+C to stop all services"

trap "echo 'Stopping services...'; kill $SERVER_PID $DISPLAY_PID 2>/dev/null; exit" INT TERM

wait