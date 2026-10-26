import os
import subprocess
from PIL import Image

# 1. 120x120 SVG Light Version
svg_120 = """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120" fill="none">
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
    <linearGradient id="bg-grad" x1="0" y1="0" x2="120" y2="120" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#ffffff" />
      <stop offset="100%" stop-color="#f8fafc" />
    </linearGradient>
    <filter id="shadow" x="-20%" y="-20%" width="140%" height="140%">
      <feDropShadow dx="0" dy="2" stdDeviation="2.5" flood-color="#0284c7" flood-opacity="0.25" />
      <feDropShadow dx="0" dy="1" stdDeviation="1.5" flood-color="#059669" flood-opacity="0.18" />
    </filter>
  </defs>

  <!-- Crisp Light Squircle with subtle luxury border -->
  <rect width="120" height="120" rx="28" fill="url(#bg-grad)" stroke="#e2e8f0" stroke-width="1.5" />

  <g filter="url(#shadow)">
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

# Save SVGs
paths_svg = [
    r"D:\pulseops-flutter\assets\icons\pulseops_logo_light.svg",
    r"D:\pulseops-flutter\web\public\favicon.svg",
    r"D:\pulseops-flutter\web\dist\favicon.svg"
]
for p in paths_svg:
    with open(p, "w", encoding="utf-8") as f:
        f.write(svg_120)
    print("Saved SVG:", p)

# Load master 512x512 rendered PNG
master_png_path = r"d:\pulseops-flutter\temp_icon.png"
master_img = Image.open(master_png_path).convert("RGBA")

# Android mipmap targets
android_targets = [
    (r"D:\pulseops-flutter\android\app\src\main\res\mipmap-mdpi\ic_launcher.png", 48),
    (r"D:\pulseops-flutter\android\app\src\main\res\mipmap-hdpi\ic_launcher.png", 72),
    (r"D:\pulseops-flutter\android\app\src\main\res\mipmap-xhdpi\ic_launcher.png", 96),
    (r"D:\pulseops-flutter\android\app\src\main\res\mipmap-xxhdpi\ic_launcher.png", 144),
    (r"D:\pulseops-flutter\android\app\src\main\res\mipmap-xxxhdpi\ic_launcher.png", 192),
]

for out_path, sz in android_targets:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    resized = master_img.resize((sz, sz), Image.Resampling.LANCZOS)
    resized.save(out_path, format="PNG")
    print(f"Saved Android icon ({sz}x{sz}): {out_path}")

# Web targets
web_targets = [
    (r"D:\pulseops-flutter\web\favicon.png", 48),
    (r"D:\pulseops-flutter\web\icons\Icon-192.png", 192),
    (r"D:\pulseops-flutter\web\icons\Icon-512.png", 512),
    (r"D:\pulseops-flutter\web\icons\Icon-maskable-192.png", 192),
    (r"D:\pulseops-flutter\web\icons\Icon-maskable-512.png", 512),
]

for out_path, sz in web_targets:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    if sz == 512:
        master_img.save(out_path, format="PNG")
    else:
        resized = master_img.resize((sz, sz), Image.Resampling.LANCZOS)
        resized.save(out_path, format="PNG")
    print(f"Saved Web icon ({sz}x{sz}): {out_path}")

# Windows .ico target
windows_ico_path = r"D:\pulseops-flutter\windows\runner\resources\app_icon.ico"
ico_sizes = [(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
master_img.save(windows_ico_path, format="ICO", sizes=ico_sizes)
print(f"Saved Windows multi-res ICO: {windows_ico_path}")

print("All icons successfully updated to the crisp Light version!")
