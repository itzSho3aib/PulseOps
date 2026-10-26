with open('lib/features/engagement/screens/wallet_screen.dart', 'r', encoding='utf-8') as f:
    lines = f.readlines()

for i in range(620, 635):
    if lines[i].strip() == 'children: [' and lines[i+1].strip() == 'children: [':
        del lines[i+1]
        print(f'Removed duplicate children: [ at {i+1}')
        break

for i in range(635, 650):
    if lines[i].strip() == "' '," or lines[i].strip() == "''":
        lines[i] = "                  '${NumberFormat(\"#,##0.00\").format(currentBalance)} ${isAr ? \"ج.م\" : \"EGP\"}',\n"
        print(f'Fixed balance text at {i+1}')
        break

with open('lib/features/engagement/screens/wallet_screen.dart', 'w', encoding='utf-8') as f:
    f.writelines(lines)
print('Done fixing!')
