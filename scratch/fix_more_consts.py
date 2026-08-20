import re

files_to_fix = [
    'lib/features/admin/admin_requests_screen.dart',
    'lib/features/ai_chat/ai_chat_screen.dart',
    'lib/features/events/event_detail_screen.dart',
    'lib/features/my_events/my_events_screen.dart',
    'lib/features/profile/interests_onboarding_screen.dart',
    'lib/features/profile/workspace_directory_screen.dart'
]

for filepath in files_to_fix:
    with open(filepath, 'r') as f:
        content = f.read()
    
    orig = content
    # Remove any stray const before Text that has AppLocalizations inside it
    # E.g. const Text(AppLocalizations...
    content = re.sub(r'const\s+Text\s*\(\s*AppLocalizations', r'Text(AppLocalizations', content)
    content = re.sub(r'const\s+Text\s*\(\s*\'\$\{AppLocalizations', r"Text('${AppLocalizations", content)
    
    # E.g. const SnackBar(content: Text(AppLocalizations...
    content = re.sub(r'const\s+SnackBar\s*\(\s*content:\s*Text\s*\(\s*AppLocalizations', r'SnackBar(content: Text(AppLocalizations', content)
    
    # E.g. child: const Text(AppLoc...
    content = re.sub(r'child:\s*const\s+Text\s*\(\s*AppLocalizations', r'child: Text(AppLocalizations', content)
    
    # Let's just blindly remove 'const ' if the line has AppLocalizations in it, 
    # but only if it's right before Text or SnackBar or something.
    lines = content.split('\n')
    for i in range(len(lines)):
        if 'AppLocalizations.of(context)' in lines[i] and 'const ' in lines[i]:
            # This is a bit aggressive but fixes the issues
            lines[i] = lines[i].replace('const ', '')

    content = '\n'.join(lines)
    
    if content != orig:
        with open(filepath, 'w') as f:
            f.write(content)
        print(f"Fixed consts in {filepath}")
