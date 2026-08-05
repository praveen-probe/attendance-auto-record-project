import pathlib

p = pathlib.Path('lib/features/admin/settings_screen.dart')
t = p.read_text(encoding='utf-8')

# Remove unused imports
t = t.replace("import '../../core/services/firebase_service.dart';\n", "")
t = t.replace("import '../../shared/widgets/app_states.dart';\n", "")
t = t.replace("import '../../shared/widgets/app_dialogs.dart';\n", "")

# Fix non-existent icons - use existing icons
t = t.replace("AppIcons.security", "AppIcons.lock")
t = t.replace("AppIcons.language", "AppIcons.settings")

p.write_text(t, encoding='utf-8')
print("Fixed settings_screen.dart")