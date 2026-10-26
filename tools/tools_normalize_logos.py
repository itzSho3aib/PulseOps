import os
from PIL import Image

def normalize_logo(src_path, dst_path, target_size=(512, 512), padding_ratio=0.15):
    im = Image.open(src_path).convert('RGBA')
    bbox = im.getbbox()
    if bbox:
        im = im.crop(bbox)
    
    # Target canvas
    cw, ch = target_size
    max_w = int(cw * (1.0 - 2 * padding_ratio))
    max_h = int(ch * (1.0 - 2 * padding_ratio))
    
    # Scale preserving aspect ratio
    w, h = im.size
    ratio = min(max_w / w, max_h / h)
    new_w = max(1, int(w * ratio))
    new_h = max(1, int(h * ratio))
    
    resized = im.resize((new_w, new_h), Image.Resampling.LANCZOS)
    
    # Create transparent square canvas
    canvas = Image.new('RGBA', target_size, (0, 0, 0, 0))
    offset_x = (cw - new_w) // 2
    offset_y = (ch - new_h) // 2
    canvas.paste(resized, (offset_x, offset_y), resized)
    
    canvas.save(dst_path, 'PNG', optimize=True)
    print(f"Normalized {os.path.basename(dst_path)}: size={canvas.size}, logo_box=({new_w}x{new_h})")

out_dir = r"d:\pulseops-flutter\assets\icons\payment"
os.makedirs(out_dir, exist_ok=True)

# 1. Vodafone
normalize_logo('voda_speech_mark_hd.png', os.path.join(out_dir, 'vodafone.png'), padding_ratio=0.10)

# 2. Orange
normalize_logo('orange_hd.png', os.path.join(out_dir, 'orange.png'), padding_ratio=0.10)

# 3. Etisalat
normalize_logo('etisalat_hd.png', os.path.join(out_dir, 'etisalat.png'), padding_ratio=0.12)

# 4. WE Pay
normalize_logo('we_hd.png', os.path.join(out_dir, 'we_pay.png'), padding_ratio=0.10)

# 5. CIB (wider aspect ratio, needs lower horizontal padding to match visual mass)
normalize_logo('cib_hd.png', os.path.join(out_dir, 'cib.png'), padding_ratio=0.08)

# 6. Visa (wide aspect ratio)
normalize_logo('visa_hd.png', os.path.join(out_dir, 'visa.png'), padding_ratio=0.08)

# 7. Mastercard
normalize_logo('mastercard_hd.png', os.path.join(out_dir, 'mastercard.png'), padding_ratio=0.10)

print("All 7 payment logos successfully normalized to HD 512x512!")
