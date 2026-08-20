import re

def rep(filepath, old, new):
    with open(filepath, 'r') as f:
        content = f.read()
    if old in content:
        content = content.replace(old, new)
        with open(filepath, 'w') as f:
            f.write(content)
            
rep('lib/features/admin/admin_requests_screen.dart', 'child: const Column(', 'child: Column(')
rep('lib/features/admin/admin_requests_screen.dart', 'child: const Row(', 'child: Row(')
rep('lib/features/ai_chat/ai_chat_screen.dart', 'items: const [', 'items: [')
rep('lib/features/events/event_detail_screen.dart', 'content: const Text(\'${AppLocalizations', 'content: Text(\'${AppLocalizations')

# also check my_events_screen.dart line 52
with open('lib/features/my_events/my_events_screen.dart', 'r') as f:
    content = f.read()
    content = content.replace("const Scaffold(body: Center(child: Text(AppLocalizations", "Scaffold(body: Center(child: Text(AppLocalizations")
with open('lib/features/my_events/my_events_screen.dart', 'w') as f:
    f.write(content)

