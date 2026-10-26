import os
import subprocess
from PIL import Image

svg_content = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512" fill="none">
  <defs>
    <linearGradient id="p-grad" x1="48" y1="16" x2="108" y2="68" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#1e40af" />
      <stop offset="35%" stop-color="#2563eb" />
      <stop offset="70%" stop-color="#0ea5e9" />
      <stop offset="100%" stop-color="#06b6d4" />
    </linearGradient>
    <linearGradient id="cross-grad" x1="16" y1="24" x2="86" y2="106" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#0891b2" />
      <stop offset="45%" stop-color="#0d9488" />
      <stop offset="100%" stop-color="#059669" />
    </linearGradient>
    <linearGradient id="bg-grad" x1="0" y1="0" x2="512" y2="512" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ffffff" />
      <stop offset="100%" stop-color="#f8fafc" />
    </linearGradient>
    <filter id="shadow" x="-20%" y="-20%" width="140%" height="140%">
      <feDropShadow dx="0" dy="5" stdDeviation="6" flood-color="#0284c7" flood-opacity="0.25" />
      <feDropShadow dx="0" dy="2" stdDeviation="3" flood-color="#059669" flood-opacity="0.18" />
    </filter>
  </defs>

  <!-- Crisp Light Squircle with subtle luxury border -->
  <rect width="512" height="512" rx="116" fill="url(#bg-grad)" stroke="#e2e8f0" stroke-width="5" />

  <g transform="translate(16, 16) scale(4.0)" filter="url(#shadow)">
    <!-- Top/Right Sweeping P-Loop -->
    <path
      d="M48 16 H80 C95 16 108 27.5 108 42 C108 56.5 95 68 80 68 H64 V52 H78 C84 52 89 47.5 89 42 C89 36.5 84 32 78 32 H48 V16 Z"
      fill="url(#p-grad)"
    />

    <!-- The Medical Cross Body (Left Arm, Bottom Leg, and Base) -->
    <path
      d="M48 24 H66 V44 H86 C91.5 44 96 48.5 96 54 C96 59.5 91.5 64 86 64 H66 V96 C66 101.5 61.5 106 56 106 C50.5 106 46 101.5 46 96 V64 H26 C20.5 64 16 59.5 16 54 C16 48.5 20.5 44 26 44 H46 V24 Z"
      fill="url(#cross-grad)"
    />

    <!-- Crisp ECG Pulse Heartbeat Line with End Node - perfectly within cross bounds -->
    <path
      d="M 20 54 H 32 L 39 40 L 49 68 L 57 46 L 62 54 H 82"
      stroke="#ffffff"
      stroke-width="5.2"
      stroke-linecap="round"
      stroke-linejoin="round"
    />

    <!-- ECG Node Dot -->
    <circle cx="84" cy="54" r="4.6" fill="#ffffff" />
  </g>
</svg>
"""

html_content = f"""<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<style>
  body {{ margin: 0; padding: 0; background: transparent; overflow: hidden; }}
  svg {{ display: block; }}
</style>
</head>
<body>
{svg_content}
</body>
</html>
"""

temp_html = r"d:\pulseops-flutter\temp_icon.html"
temp_png = r"d:\pulseops-flutter\temp_icon.png"

with open(temp_html, "w", encoding="utf-8") as f:
    f.write(html_content)

edge_path = r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
cmd = [
    edge_path,
    "--headless=new",
    "--disable-gpu",
    "--window-size=512,512",
    "--default-background-color=00000000",
    f"--screenshot={temp_png}",
    temp_html
]

subprocess.run(cmd, check=True)
print("Updated screenshot saved.")
