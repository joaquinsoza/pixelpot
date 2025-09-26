#!/usr/bin/env python3
import os
import time
import subprocess
import requests
import signal
import sys
from pathlib import Path

class ImageDisplay:
    def __init__(self, server_url="http://localhost:3000", display_time=10, uploads_dir=None):
        self.server_url = server_url
        self.display_time = display_time
        self.current_process = None
        self.running = True

        # Determine uploads directory
        if uploads_dir:
            self.uploads_dir = Path(uploads_dir)
        else:
            # Use relative path from script location
            script_dir = Path(__file__).parent.absolute()
            self.uploads_dir = script_dir.parent / "uploads"

        print(f"Using uploads directory: {self.uploads_dir}")

    def signal_handler(self, signum, frame):
        print("\nShutting down display...")
        self.running = False
        self.clear_display()
        sys.exit(0)

    def clear_display(self):
        if self.current_process:
            self.current_process.terminate()
            self.current_process = None
        subprocess.run(['sudo', 'killall', 'fbi'], stderr=subprocess.DEVNULL)

    def get_images(self):
        try:
            response = requests.get(f"{self.server_url}/images", timeout=5)
            if response.status_code == 200:
                return response.json()
        except Exception as e:
            print(f"Error fetching images: {e}")
        return []

    def display_image(self, image_path):
        try:
            self.clear_display()

            cmd = [
                'sudo', 'fbi',
                '-T', '1',
                '-d', '/dev/fb0',
                '--noverbose',
                '-a',
                str(image_path)
            ]

            self.current_process = subprocess.Popen(
                cmd,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL
            )

            return True
        except Exception as e:
            print(f"Error displaying image: {e}")
            return False

    def display_from_uploads(self, image_filename):
        try:
            # Use local file path instead of downloading
            image_path = self.uploads_dir / image_filename

            if not image_path.exists():
                print(f"Image not found: {image_path}")
                return False

            return self.display_image(image_path)
        except Exception as e:
            print(f"Error displaying {image_filename}: {e}")
        return False

    def run(self):
        signal.signal(signal.SIGINT, self.signal_handler)
        signal.signal(signal.SIGTERM, self.signal_handler)

        print(f"PixelPot Display started")
        print(f"Server: {self.server_url}")
        print(f"Display time: {self.display_time}s per image")
        print("Press Ctrl+C to stop\n")

        image_index = 0
        last_image_list = []

        while self.running:
            images = self.get_images()

            if not images:
                print("No images available. Waiting...")
                self.show_waiting_screen()
                time.sleep(5)
                continue

            if images != last_image_list:
                print(f"Image list updated. Found {len(images)} images")
                last_image_list = images
                image_index = 0

            current_image = images[image_index]
            print(f"Displaying: {current_image['filename']} ({image_index + 1}/{len(images)})")

            if self.display_from_uploads(current_image['filename']):
                time.sleep(self.display_time)
            else:
                time.sleep(2)

            image_index = (image_index + 1) % len(images)

    def show_waiting_screen(self):
        try:
            subprocess.run([
                'sudo', 'fbi',
                '-T', '1',
                '-d', '/dev/fb0',
                '--noverbose',
                '-t', '5',
                '-c',
                '<(echo "Waiting for images...")'
            ], stderr=subprocess.DEVNULL, shell=True)
        except:
            pass

if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description='PixelPot Display Service')
    parser.add_argument('--server', default='http://localhost:3000', help='Server URL')
    parser.add_argument('--time', type=int, default=10, help='Display time per image (seconds)')
    parser.add_argument('--uploads-dir', help='Path to uploads directory (auto-detected if not specified)')

    args = parser.parse_args()

    display = ImageDisplay(
        server_url=args.server,
        display_time=args.time,
        uploads_dir=args.uploads_dir
    )
    display.run()