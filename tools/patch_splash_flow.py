# 1. Update splash_screen.dart
splash_path = r"D:\pulseops-flutter\lib\features\splash\screens\splash_screen.dart"
with open(splash_path, "r", encoding="utf-8") as f:
    splash_text = f.read()

if "import 'package:flutter/foundation.dart';" not in splash_text:
    splash_text = "import 'package:flutter/foundation.dart';\n" + splash_text

old_nav = """    if (auth.isAuthenticated) {
      context.go('/dashboard');
    } else {
      context.go('/landing');
    }"""

new_nav = """    if (auth.isAuthenticated) {
      context.go('/dashboard');
    } else {
      if (!kIsWeb) {
        context.go('/login');
      } else {
        context.go('/landing');
      }
    }"""

if old_nav in splash_text:
    splash_text = splash_text.replace(old_nav, new_nav, 1)
    with open(splash_path, "w", encoding="utf-8") as f:
        f.write(splash_text)
    print("SUCCESS: splash_screen.dart updated")
else:
    print("Warning: old_nav not found in splash_screen.dart")

# 2. Update app_router.dart
router_path = r"D:\pulseops-flutter\lib\core\router\app_router.dart"
with open(router_path, "r", encoding="utf-8") as f:
    router_text = f.read()

if "import 'package:flutter/foundation.dart';" not in router_text:
    router_text = "import 'package:flutter/foundation.dart';\n" + router_text

old_redirect = """        redirect: (context, state) {
          final auth = ref.read(authProvider);
          if (auth.isAuthenticated) {
            return '/dashboard';
          }
          return '/landing';
        },"""

new_redirect = """        redirect: (context, state) {
          final auth = ref.read(authProvider);
          if (auth.isAuthenticated) {
            return '/dashboard';
          }
          if (!kIsWeb) {
            return '/login';
          }
          return '/landing';
        },"""

if old_redirect in router_text:
    router_text = router_text.replace(old_redirect, new_redirect, 1)
    with open(router_path, "w", encoding="utf-8") as f:
        f.write(router_text)
    print("SUCCESS: app_router.dart updated")
else:
    print("Warning: old_redirect not found in app_router.dart")
