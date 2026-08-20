import os
import re

missing_ru_translations = {
    'hubs': 'Хабы',
    'resetGame': 'Сбросить игру',
    'scheduleSaved': 'Расписание сохранено',
    'quizEnded': 'Викторина завершена',
    'purpose': 'Цель',
    'quizSettings': 'Настройки викторины',
    'schedule': 'Расписание',
    'runNow': 'Запустить сейчас',
    'timeUp': 'Время вышло!',
    'finished': 'Завершено',
    'requestPending': 'Запрос на рассмотрении',
    'getReady': 'Приготовьтесь...',
    'experienceHint': 'Опыт проведения мероприятий',
    'noHubPostsYet': 'Пока нет публикаций',
    'noSchedule': 'Нет расписания',
    'verificationDocument': 'Документ подтверждения',
    'shareHubHint': 'Поделитесь чем-нибудь...',
    'secondsPerQ': 'Сек. на вопрос',
    'errorLoadingHubs': 'Ошибка загрузки',
    'organizerGateDesc': 'Станьте организатором, чтобы создавать масштабные события.',
    'seedDefaults': 'Стандартные',
    'saveSettings': 'Сохранить настройки',
    'stem': 'STEM',
    'authorLabel': 'Автор',
    'organizerVerificationDesc': 'Пожалуйста, предоставьте подтверждение статуса.',
    'becomeOrganizer': 'Стать организатором',
    'noResourcesAvailable': 'Нет доступных ресурсов',
    'requestSent': 'Запрос отправлен',
    'requestPendingDesc': 'Ваш запрос находится на модерации.',
    'tapToUpload': 'Нажмите, чтобы загрузить',
    'movingToNext': 'Переход...',
    'dataMavjudEmas': 'Данные отсутствуют',
    'noHubsFound': 'Хабы не найдены',
    'scheduledFor': 'Запланировано на',
    'requestReviewDescription': 'Запрос проверяется',
    'startsIn': 'Начнется через',
    'submitRequest': 'Отправить запрос',
    'requestUnderReview': 'Запрос на рассмотрении',
    'purposeHint': 'Для чего вы хотите стать организатором?',
    'organizerVerification': 'Верификация',
    'backToExplore': 'К мероприятиям',
    'errorLoadingPosts': 'Ошибка при загрузке',
    'verificationDocHint': 'Ссылка на документ',
    'scheduled': 'Запланировано',
    'quizScheduled': 'Викторина запланирована',
    'others': 'Другое'
}

missing_uz_translations = {
    'orgDirectory': 'Tashkilotlar katalogi',
    'mustOwnOrRepresentOrg': 'Tashkilotga egalik qilishingiz yoki vakil bo\'lishingiz kerak.'
}

new_keys = {
    'aiEventPromptHint': {
        'en': 'Describe your event idea...',
        'uz': 'Tadbir g\'oyasini ayting yoki yozing...',
        'ru': 'Опишите идею вашего мероприятия...'
    },
    'aiEventEmptyPrompt': {
        'en': 'Please describe or write about your event!',
        'uz': 'Iltimos, tadbir haqida gapiring yoki matn yozing!',
        'ru': 'Пожалуйста, опишите ваше мероприятие!'
    },
    'aiEventAnalyzing': {
        'en': 'Analyzing audio and text...',
        'uz': 'Ovoz va matn tahlil qilinmoqda...',
        'ru': 'Анализируем аудио и текст...'
    },
    'aiEventStructuring': {
        'en': 'Extracting structure and logic...',
        'uz': 'Event strukturasi va mantiq ajratilmoqda...',
        'ru': 'Извлекаем структуру и логику...'
    },
    'confirm': {
        'en': 'Confirm',
        'uz': 'Tasdiqlash',
        'ru': 'Подтвердить'
    },
    'errorLoadingParticipants': {
        'en': 'Error loading participants:',
        'uz': 'Qatnashchilarni yuklashda xatolik:',
        'ru': 'Ошибка при загрузке участников:'
    },
    'following': {
        'en': 'Following',
        'uz': 'Obuna bo\'lgan',
        'ru': 'Вы подписаны'
    },
    'errorLoadingAnswers': {
        'en': 'Error loading answers.',
        'uz': 'Javoblarni yuklashda xatolik.',
        'ru': 'Ошибка при загрузке ответов.'
    },
    'editProfile': {
        'en': 'Edit Profile',
        'uz': 'Profilni tahrirlash',
        'ru': 'Редактировать профиль'
    },
    'savingProfile': {
        'en': 'Saving Profile...',
        'uz': 'Profil saqlanmoqda...',
        'ru': 'Сохранение профиля...'
    },
    'socialProfiles': {
        'en': 'Social Profiles',
        'uz': 'Ijtimoiy tarmoqlar',
        'ru': 'Социальные сети'
    },
    'topSkills': {
        'en': 'Top Skills',
        'uz': 'Asosiy ko\'nikmalar',
        'ru': 'Главные навыки'
    },
    'saveChanges': {
        'en': 'Save Changes',
        'uz': 'O\'zgarishlarni saqlash',
        'ru': 'Сохранить изменения'
    },
    'userNotFound': {
        'en': 'User not found',
        'uz': 'Foydalanuvchi topilmadi',
        'ru': 'Пользователь не найден'
    },
    'selectStatusPlease': {
        'en': 'Please select your status.',
        'uz': 'Iltimos, maqomingizni tanlang.',
        'ru': 'Пожалуйста, выберите ваш статус.'
    },
    'select3InterestsPlease': {
        'en': 'Please select at least 3 interests.',
        'uz': 'Iltimos, kamida 3 ta qiziqish tanlang.',
        'ru': 'Пожалуйста, выберите как минимум 3 интереса.'
    },
    'invalidLinkedIn': {
        'en': 'Please enter a valid LinkedIn URL (e.g. https://www.linkedin.com/in/username)',
        'uz': 'Iltimos, to\'liq LinkedIn havolasini kiriting (Masalan: https://www.linkedin.com/in/username)',
        'ru': 'Пожалуйста, введите правильную ссылку LinkedIn'
    },
    'shortBio': {
        'en': 'Short Bio',
        'uz': 'Qisqacha o\'zingiz haqingizda',
        'ru': 'Краткая биография'
    },
    'whatArePassions': {
        'en': 'What are your passions?',
        'uz': 'Nimalarga qiziqasiz?',
        'ru': 'Чем вы увлекаетесь?'
    },
    'select3ToPersonalize': {
        'en': 'Select at least 3 interests to personalize your feed.',
        'uz': 'Tasmangizni moslashtirish uchun kamida 3 ta qiziqish tanlang.',
        'ru': 'Выберите хотя бы 3 интереса, чтобы персонализировать ленту.'
    },
    'socialLinksTitle': {
        'en': 'Social Links',
        'uz': 'Ijtimoiy tarmoq havolalari',
        'ru': 'Ссылки на соцсети'
    },
    'socialLinksDesc': {
        'en': 'Drop your links here. Help the community discover you!',
        'uz': 'Havolalarni bu yerga kiriting. Boshqalar sizni topishiga yordam bering!',
        'ru': 'Оставьте свои ссылки здесь. Помогите сообществу найти вас!'
    },
    'errorOpeningPrivateHub': {
        'en': 'Error opening Private Hub:',
        'uz': 'Shaxsiy Hubni ochishda xatolik:',
        'ru': 'Ошибка при открытии приватного хаба:'
    },
    'globalHubCreated': {
        'en': 'Global Brand Hub created successfully!',
        'uz': 'Global Brand Hub muvaffaqiyatli yaratildi!',
        'ru': 'Global Brand Hub успешно создан!'
    },
    'errorCreatingGlobalHub': {
        'en': 'Error creating Global Hub:',
        'uz': 'Global Hub yaratishda xatolik:',
        'ru': 'Ошибка при создании глобального хаба:'
    },
    'globalHubLogoUpdated': {
        'en': 'Global Hub logo updated successfully!',
        'uz': 'Global Hub logotipi muvaffaqiyatli yangilandi!',
        'ru': 'Логотип глобального хаба успешно обновлен!'
    },
    'failedToUploadLogo': {
        'en': 'Failed to upload logo:',
        'uz': 'Logotipni yuklashda xatolik:',
        'ru': 'Не удалось загрузить логотип:'
    },
    'errorUpdatingGlobalHub': {
        'en': 'Error updating Global Hub:',
        'uz': 'Global Hubni yangilashda xatolik:',
        'ru': 'Ошибка при обновлении глобального хаба:'
    },
    'globalHubDeleted': {
        'en': 'Global Brand Hub deleted successfully!',
        'uz': 'Global Brand Hub muvaffaqiyatli o\'chirildi!',
        'ru': 'Global Brand Hub успешно удален!'
    },
    'errorDeletingGlobalHub': {
        'en': 'Error deleting Global Hub:',
        'uz': 'Global Hubni o\'chirishda xatolik:',
        'ru': 'Ошибка при удалении глобального хаба:'
    },
    'calculatingResults': {
        'en': 'Calculating Results...',
        'uz': 'Natijalar hisoblanmoqda...',
        'ru': 'Подсчет результатов...'
    },
    'failedToLoadImage': {
        'en': 'Failed to load image preview',
        'uz': 'Rasm nusxasini yuklashda xatolik',
        'ru': 'Не удалось загрузить превью изображения'
    },
    'openInBrowser': {
        'en': 'Open in Browser',
        'uz': 'Brauzerda ochish',
        'ru': 'Открыть в браузере'
    },
    'couldNotOpenDoc': {
        'en': 'Could not open document link',
        'uz': 'Hujjat havolasini ochib bo\'lmadi',
        'ru': 'Не удалось открыть ссылку на документ'
    },
    'pleaseSignIn': {
        'en': 'Please sign in',
        'uz': 'Iltimos, tizimga kiring',
        'ru': 'Пожалуйста, войдите в систему'
    },
    'deleteEvent': {
        'en': 'Delete Event',
        'uz': 'Tadbirni o\'chirish',
        'ru': 'Удалить мероприятие'
    },
    'confirmDeleteMessage': {
        'en': 'Are you sure you want to delete this event?',
        'uz': 'Ushbu tadbirni o\'chirib tashlashni xohlaysizmi?',
        'ru': 'Вы уверены, что хотите удалить это мероприятие?'
    },
    'confirmDeleteMessageHub': {
        'en': 'Are you sure you want to delete this message?',
        'uz': 'Ushbu xabarni o\'chirmoqchimisiz?',
        'ru': 'Вы уверены, что хотите удалить это сообщение?'
    },
    'onlyOwnerDelete': {
        'en': 'Only the event owner or admin can delete this event.',
        'uz': 'Faqat tadbir egasi yoki admin tadbirni o\'chirishi mumkin.',
        'ru': 'Только владелец или админ могут удалить это мероприятие.'
    },
    'genderMale': {
        'en': 'Male',
        'uz': 'Erkak',
        'ru': 'Мужской'
    },
    'genderFemale': {
        'en': 'Female',
        'uz': 'Ayol',
        'ru': 'Женский'
    },
    'versionPrefix': {
        'en': 'Version:',
        'uz': 'Versiya:',
        'ru': 'Версия:'
    },
    'restoringPurchases': {
        'en': 'Restoring purchases...',
        'uz': 'Xaridlar tiklanmoqda...',
        'ru': 'Восстановление покупок...'
    },
    'anErrorOccurred': {
        'en': 'An error occurred:',
        'uz': 'Xatolik yuz berdi:',
        'ru': 'Произошла ошибка:'
    }
}

file_path = 'lib/core/l10n/app_localizations.dart'

with open(file_path, 'r') as f:
    lines = f.readlines()

def format_key(k, v):
    return f"      '{k}': '{v.replace(chr(39), chr(92)+chr(39))}',\n"

# We'll parse the file and inject lines right before the closing bracket of each dict
out_lines = []
in_dict = None
for i, line in enumerate(lines):
    if line.strip() == "'en': {":
        in_dict = 'en'
    elif line.strip() == "'uz': {":
        in_dict = 'uz'
    elif line.strip() == "'ru': {":
        in_dict = 'ru'
    
    if line.strip() == "}," or (line.strip() == "};" and in_dict):
        # Time to insert new keys
        if in_dict == 'en':
            for nk, vals in new_keys.items():
                out_lines.append(format_key(nk, vals['en']))
        elif in_dict == 'uz':
            for nk, vals in missing_uz_translations.items():
                out_lines.append(format_key(nk, vals))
            for nk, vals in new_keys.items():
                out_lines.append(format_key(nk, vals['uz']))
        elif in_dict == 'ru':
            for nk, vals in missing_ru_translations.items():
                out_lines.append(format_key(nk, vals))
            for nk, vals in new_keys.items():
                out_lines.append(format_key(nk, vals['ru']))
        in_dict = None

    out_lines.append(line)

with open(file_path, 'w') as f:
    f.writelines(out_lines)

print("Injected new keys successfully.")
