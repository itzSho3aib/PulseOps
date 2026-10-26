path = r"D:\pulseops-flutter\lib\features\assistant\providers\assistant_provider.dart"
with open(path, "r", encoding="utf-8") as f:
    t = f.read()

old_s = "(docNameLower.contains('كريم') && lower.contains('كريم')) ||"
new_s = "(docNameLower.contains('نيللي') && lower.contains('نيللي')) ||\n                (docNameLower.contains('كريم') && lower.contains('كريم') && !lower.contains('نيللي')) ||"

if old_s in t:
    t = t.replace(old_s, new_s)
    with open(path, "w", encoding="utf-8") as f:
        f.write(t)
    print("SUCCESS: patch_cancel applied")
else:
    print("WARNING: old_s not found")
