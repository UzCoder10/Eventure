import os

replacements = {
    'lib/features/events/ai_event_creator_screen.dart': [
        ('Text("Iltimos, tadbir haqida gapiring yoki matn yozing!")', "Text(AppLocalizations.of(context).get('aiEventEmptyPrompt'))"),
        ('Text("Ovoz va matn tahlil qilinmoqda...")', "Text(AppLocalizations.of(context).get('aiEventAnalyzing'))"),
        ('Text("Event strukturasi va mantiq ajratilmoqda...")', "Text(AppLocalizations.of(context).get('aiEventStructuring'))"),
        ('Text("Xatolik yuz berdi: $e")', "Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e')"),
        ("Text('Bekor qilish')", "Text(AppLocalizations.of(context).get('cancel'))"),
        ("Text('Tasdiqlash')", "Text(AppLocalizations.of(context).get('confirm'))"),
        ("Text('Tadbir g\\'oyasini ayting yoki yozing...')", "Text(AppLocalizations.of(context).get('aiEventPromptHint'))"),
        ('_currentStepText = "Ovoz va matn tahlil qilinmoqda...";', "_currentStepText = AppLocalizations.of(context).get('aiEventAnalyzing');"),
        ('_currentStepText = "Event strukturasi va mantiq ajratilmoqda...";', "_currentStepText = AppLocalizations.of(context).get('aiEventStructuring');")
    ],
    'lib/features/events/participants_list_screen.dart': [
        ("Text('Error loading participants: ${snapshot.error}')", "Text('${AppLocalizations.of(context).get('errorLoadingParticipants')} ${snapshot.error}')"),
        ("Text('Following'", "Text(AppLocalizations.of(context).get('following')")
    ],
    'lib/features/events/registration_form_screen.dart': [
        ("Text('Error: $e')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e')")
    ],
    'lib/features/events/participant_answers_screen.dart': [
        ("Text('Error loading answers.')", "Text(AppLocalizations.of(context).get('errorLoadingAnswers'))")
    ],
    'lib/features/profile/edit_profile_screen.dart': [
        ("Text('Error: $e')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e')"),
        ("Text('Edit Profile')", "Text(AppLocalizations.of(context).get('editProfile'))"),
        ("Text('Saving Profile...'", "Text(AppLocalizations.of(context).get('savingProfile')"),
        ("Text('Social Profiles'", "Text(AppLocalizations.of(context).get('socialProfiles')"),
        ("Text('Top Skills'", "Text(AppLocalizations.of(context).get('topSkills')"),
        ("Text('Save Changes'", "Text(AppLocalizations.of(context).get('saveChanges')")
    ],
    'lib/features/profile/public_profile_screen.dart': [
        ("Text('User not found'", "Text(AppLocalizations.of(context).get('userNotFound')"),
        ("Text('Cancel')", "Text(AppLocalizations.of(context).get('cancel'))")
    ],
    'lib/features/profile/interests_onboarding_screen.dart': [
        ("Text('Please select your status.')", "Text(AppLocalizations.of(context).get('selectStatusPlease'))"),
        ("Text('Please select at least 3 interests.')", "Text(AppLocalizations.of(context).get('select3InterestsPlease'))"),
        ("Text('Iltimos, to‘liq LinkedIn havolasini kiriting (Masalan: https://www.linkedin.com/in/username)')", "Text(AppLocalizations.of(context).get('invalidLinkedIn'))"),
        ("Text('Short Bio'", "Text(AppLocalizations.of(context).get('shortBio')"),
        ("Text('What are your passions?'", "Text(AppLocalizations.of(context).get('whatArePassions')"),
        ("Text('Select at least 3 interests to personalize your feed.'", "Text(AppLocalizations.of(context).get('select3ToPersonalize')"),
        ("Text('Social Links'", "Text(AppLocalizations.of(context).get('socialLinksTitle')"),
        ("Text('Drop your links here. Help the community discover you!'", "Text(AppLocalizations.of(context).get('socialLinksDesc')")
    ],
    'lib/features/profile/request_organizer_screen.dart': [
        ("Text('Error: $e')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e')")
    ],
    'lib/features/profile/workspace_directory_screen.dart': [
        ("Text('Error opening Private Hub: $e')", "Text('${AppLocalizations.of(context).get('errorOpeningPrivateHub')} $e')"),
        ("Text('Global Brand Hub created successfully!')", "Text(AppLocalizations.of(context).get('globalHubCreated'))"),
        ("Text('Error creating Global Hub: $e')", "Text('${AppLocalizations.of(context).get('errorCreatingGlobalHub')} $e')"),
        ("Text('Global Hub logo updated successfully!')", "Text(AppLocalizations.of(context).get('globalHubLogoUpdated'))"),
        ("Text('Failed to upload logo: $e')", "Text('${AppLocalizations.of(context).get('failedToUploadLogo')} $e')"),
        ("Text('Error updating Global Hub: $e')", "Text('${AppLocalizations.of(context).get('errorUpdatingGlobalHub')} $e')"),
        ("Text('Global Brand Hub deleted successfully!')", "Text(AppLocalizations.of(context).get('globalHubDeleted'))"),
        ("Text('Error deleting Global Hub: $e')", "Text('${AppLocalizations.of(context).get('errorDeletingGlobalHub')} $e')"),
        ("Text('Cancel')", "Text(AppLocalizations.of(context).get('cancel'))"),
        ("Text('Save')", "Text(AppLocalizations.of(context).get('saveChanges'))"),
        ("Text('Delete')", "Text(AppLocalizations.of(context).get('deleteEvent'))")
    ],
    'lib/features/quiz/quiz_builder_screen.dart': [
        ("Text('Error: $e')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e')")
    ],
    'lib/features/quiz/quiz_result_screen.dart': [
        ("Text('Calculating Results...'", "Text(AppLocalizations.of(context).get('calculatingResults')")
    ],
    'lib/features/admin/admin_requests_screen.dart': [
        ("Text('Failed to load image preview'", "Text(AppLocalizations.of(context).get('failedToLoadImage')"),
        ("Text('Open in Browser'", "Text(AppLocalizations.of(context).get('openInBrowser')"),
        ("Text('Could not open document link')", "Text(AppLocalizations.of(context).get('couldNotOpenDoc'))"),
        ("Text('Error: ${snapshot.error}')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} ${snapshot.error}')")
    ],
    'lib/features/settings/settings_screen.dart': [
        ("Text('Version: ${packageInfo.version}+${packageInfo.buildNumber}'", "Text('${AppLocalizations.of(context).get('versionPrefix')} ${packageInfo.version}+${packageInfo.buildNumber}'"),
        ("Text('Restoring purchases...')", "Text(AppLocalizations.of(context).get('restoringPurchases'))")
    ],
    'lib/features/my_events/my_events_screen.dart': [
        ("Text('Please sign in')", "Text(AppLocalizations.of(context).get('pleaseSignIn'))"),
        ("Text(\"Tadbirni o'chirish\"", "Text(AppLocalizations.of(context).get('deleteEvent')"),
        ("Text(\"Bekor qilish\")", "Text(AppLocalizations.of(context).get('cancel'))"),
        ("Text(\"Tasdiqlayman\"", "Text(AppLocalizations.of(context).get('confirm')"),
        ("Text('Only the event owner or admin can delete this event.')", "Text(AppLocalizations.of(context).get('onlyOwnerDelete'))")
    ],
    'lib/features/hubs/hub_detail_screen.dart': [
        ("Text(\"Ushbu xabarni o'chirmoqchimisiz?\")", "Text(AppLocalizations.of(context).get('confirmDeleteMessageHub'))"),
        ("Text(\"Bekor qilish\")", "Text(AppLocalizations.of(context).get('cancel'))"),
        ("Text('Bekor qilish')", "Text(AppLocalizations.of(context).get('cancel'))")
    ],
    'lib/features/ai_chat/ai_chat_screen.dart': [
        ("Text('Male')", "Text(AppLocalizations.of(context).get('genderMale'))"),
        ("Text('Female')", "Text(AppLocalizations.of(context).get('genderFemale'))"),
        ("Text('OK')", "Text(AppLocalizations.of(context).get('ok'))")
    ],
    'lib/features/events/event_detail_screen.dart': [
        ("Text('Could not open calendar: $e')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e')"),
        ("Text('Error: ${snapshot.error}')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} ${snapshot.error}')"),
        ("Text('Cancel')", "Text(AppLocalizations.of(context).get('cancel'))"),
        ("Text('Could not launch: $e')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e')"),
        ("Text('Invalid url format.')", "Text('${AppLocalizations.of(context).get('anErrorOccurred')} format')")
    ]
}

def add_import_if_needed(content):
    import_stmt = "import 'package:eventure/core/l10n/app_localizations.dart';"
    if 'AppLocalizations' in content and import_stmt not in content:
        if "import '../../core/l10n/app_localizations.dart';" in content: return content
        if "import '../../../core/l10n/app_localizations.dart';" in content: return content
        if "import '../core/l10n/app_localizations.dart';" in content: return content
        
        # Inject just after the first import
        lines = content.split('\n')
        for i, line in enumerate(lines):
            if line.startswith('import '):
                lines.insert(i, import_stmt)
                return '\n'.join(lines)
    return content

for file_path, reps in replacements.items():
    if not os.path.exists(file_path):
        print(f"Skipping {file_path}, not found.")
        continue
    
    with open(file_path, 'r') as f:
        content = f.read()
        
    original = content
    for old, new in reps:
        content = content.replace(old, new)
        
    content = add_import_if_needed(content)
        
    if content != original:
        with open(file_path, 'w') as f:
            f.write(content)
        print(f"Updated {file_path}")

print("Replacement complete.")
