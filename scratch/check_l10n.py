import re

with open('lib/core/l10n/app_localizations.dart', 'r') as f:
    content = f.read()

# very naive parsing just to get an idea
en_match = re.search(r"'en':\s*{(.*?)}", content, re.DOTALL)
uz_match = re.search(r"'uz':\s*{(.*?)}", content, re.DOTALL)
ru_match = re.search(r"'ru':\s*{(.*?)}", content, re.DOTALL)

def extract_keys(text):
    if not text: return set()
    # Matches strings in quotes before a colon
    keys = re.findall(r"'([^']+)':", text)
    return set(keys)

en_keys = extract_keys(en_match.group(1)) if en_match else set()
uz_keys = extract_keys(uz_match.group(1)) if uz_match else set()
ru_keys = extract_keys(ru_match.group(1)) if ru_match else set()

print(f"EN keys: {len(en_keys)}")
print(f"UZ keys: {len(uz_keys)}")
print(f"RU keys: {len(ru_keys)}")
print(f"Missing in UZ: {len(en_keys - uz_keys)}")
print(f"Missing in RU: {len(en_keys - ru_keys)}")
