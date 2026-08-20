import re

with open('lib/features/events/event_detail_screen.dart', 'r') as f:
    lines = f.readlines()

in_tabbar_view = False
brace_count = 0
bracket_count = 0
children_lines = []
start_idx = 3745 # 0-indexed

for i in range(start_idx, len(lines)):
    line = lines[i]
    if 'TabBarView(' in line:
        in_tabbar_view = True
    
    if in_tabbar_view:
        brace_count += line.count('{') - line.count('}')
        bracket_count += line.count('[') - line.count(']')
        paren_count = line.count('(') - line.count(')')
        if bracket_count == 1 and line.strip() != 'children: [' and line.strip() != '],' and line.strip() != '':
            # Just print the first few characters of direct children of the TabBarView children array
            if len(line) - len(line.lstrip()) == 20:
                print(f"{i+1}: {line.strip()}")

