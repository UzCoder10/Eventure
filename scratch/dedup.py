import re

with open('lib/core/l10n/app_localizations.dart', 'r') as f:
    lines = f.readlines()

new_lines = []
current_lang = None
seen_keys = set()

for line in lines:
    if line.strip() == "'en': {":
        current_lang = 'en'
        seen_keys = set()
        new_lines.append(line)
        continue
    elif line.strip() == "'uz': {":
        current_lang = 'uz'
        seen_keys = set()
        new_lines.append(line)
        continue
    elif line.strip() == "'ru': {":
        current_lang = 'ru'
        seen_keys = set()
        new_lines.append(line)
        continue
    elif line.strip() in ["},", "};"] and current_lang:
        current_lang = None
        new_lines.append(line)
        continue
        
    if current_lang and line.strip().startswith("'") and "': " in line:
        key = line.split("': ")[0].strip().strip("'")
        if key in seen_keys:
            # duplicate found, skip
            continue
        else:
            seen_keys.add(key)
            new_lines.append(line)
    else:
        new_lines.append(line)

with open('lib/core/l10n/app_localizations.dart', 'w') as f:
    f.writelines(new_lines)

print("Deduplicated successfully.")
