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

print("Missing in UZ:", en_keys - uz_keys)
print("Missing in RU:", en_keys - ru_keys)
