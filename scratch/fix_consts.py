import os
import glob

def remove_invalid_consts(filepath):
    with open(filepath, 'r') as f:
        content = f.read()
    
    orig = content
    # Remove const before Text(AppLocalizations
    content = content.replace("const Text(AppLocalizations", "Text(AppLocalizations")
    content = content.replace("const Text('${AppLocalizations", "Text('${AppLocalizations")
    
    # Remove const before SnackBar(content: Text(AppLocalizations
    content = content.replace("const SnackBar(content: Text(AppLocalizations", "SnackBar(content: Text(AppLocalizations")
    content = content.replace("const SnackBar(content: Text('${AppLocalizations", "SnackBar(content: Text('${AppLocalizations")
    
    # Also handle some edge cases like 'child: const Text(AppLoc'
    content = content.replace("child: const Text(AppLocalizations", "child: Text(AppLocalizations")
    
    if content != orig:
        with open(filepath, 'w') as f:
            f.write(content)
        print(f"Fixed consts in {filepath}")

for root, dirs, files in os.walk('lib/features'):
    for file in files:
        if file.endswith('.dart'):
            remove_invalid_consts(os.path.join(root, file))
