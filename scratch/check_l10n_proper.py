import re

with open('lib/core/l10n/app_localizations.dart', 'r') as f:
    lines = f.readlines()

en_keys = set()
uz_keys = set()
ru_keys = set()

current_lang = None

for line in lines:
    line = line.strip()
    if line.startswith("'en': {"):
        current_lang = 'en'
        continue
    elif line.startswith("'uz': {"):
        current_lang = 'uz'
        continue
    elif line.startswith("'ru': {"):
        current_lang = 'ru'
        continue
    elif line == "};":
        current_lang = None
    
    if current_lang and line.startswith("'") and "': '" in line:
        key = line.split("': '")[0].strip("'")
        if current_lang == 'en':
            en_keys.add(key)
        elif current_lang == 'uz':
            uz_keys.add(key)
        elif current_lang == 'ru':
            ru_keys.add(key)

print(f"EN keys: {len(en_keys)}")
print(f"UZ keys: {len(uz_keys)}")
print(f"RU keys: {len(ru_keys)}")
print(f"Missing in UZ: {len(en_keys - uz_keys)}")
print(f"Missing in RU: {len(en_keys - ru_keys)}")
