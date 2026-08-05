import pathlib

p = pathlib.Path('lib/features/admin/settings_screen.dart')
t = p.read_text(encoding='utf-8')

# Replace non-existent public icon with settings icon
t = t.replace("AppIcons.public", "AppIcons.settings")

p.write_text(t, encoding='utf-8')
print("Fixed public icon")