with open('lib/features/appointments/screens/book_appointment_screen.dart', 'r', encoding='utf-8') as f:
    lines = f.readlines()

# find _startOnlineCheckout
start_idx = None
end_idx = None
for i, line in enumerate(lines):
    if 'Future<void> _startOnlineCheckout(' in line:
        start_idx = i
        break

if start_idx is not None:
    for i in range(start_idx, len(lines)):
        if lines[i].startswith('  Future<void> _showPaymentPendingDialog'):
            end_idx = i
            break

if start_idx is not None and end_idx is not None:
    print(f'Removing lines {start_idx} to {end_idx}')
    lines = lines[:start_idx] + lines[end_idx:]
    with open('lib/features/appointments/screens/book_appointment_screen.dart', 'w', encoding='utf-8') as f:
        f.writelines(lines)
    print('Removed _startOnlineCheckout successfully')
else:
    print('Indices not found:', start_idx, end_idx)
