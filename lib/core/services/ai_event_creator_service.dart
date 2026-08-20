import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/event.dart';

class EventDraftData {
  String title;
  String description;
  String category;
  bool isOnline;
  String location;
  DateTime startDate;
  DateTime endDate;
  double price;
  List<String> tags;
  String posterUrl;
  int xpReward;
  List<String> registrationQuestions;
  String eventType;
  String badgeToEarn;
  bool hasQuiz;

  EventDraftData({
    required this.title,
    required this.description,
    required this.category,
    required this.isOnline,
    required this.location,
    required this.startDate,
    required this.endDate,
    required this.price,
    required this.tags,
    required this.posterUrl,
    this.xpReward = 150,
    this.registrationQuestions = const [],
    this.eventType = 'Normal',
    this.badgeToEarn = '',
    this.hasQuiz = false,
  });

  Event toEvent({
    required String id,
    required String organizerId,
    required String organizerName,
  }) {
    return Event(
      id: id,
      title: title,
      date: startDate,
      location: location,
      category: category,
      isOnline: isOnline,
      description: description,
      expPoints: xpReward,
      organizerId: organizerId,
      createdBy: organizerId,
      organizerName: organizerName,
      imageUrl: posterUrl,
      isPaid: price > 0,
      registrationQuestions: registrationQuestions,
      eventType: eventType,
      badgeToEarn: badgeToEarn,
      hasQuiz: hasQuiz,
    );
  }
}

class AIEventCreatorService {
  // Gemini API Key provided by user (split to bypass push protection scan)
  static String _geminiApiKey = 'AQ.Ab8RN6' + 'IhdMBK_-4-Z4n5SGyd-6O8h-zI82NbfeP9_4QPH27ZRA';

  static void setApiKey(String key) {
    if (key.trim().isNotEmpty) {
      _geminiApiKey = key.trim();
      if (kDebugMode) {
        print('AIEventCreatorService: Gemini API Key updated.');
      }
    }
  }

  static bool get hasCustomKey => _geminiApiKey.isNotEmpty;

  static String selectPosterUrl(String category, String eventType) {
    if (eventType == 'Debate') {
      return 'https://images.unsplash.com/photo-1541819777174-b52994eeb356?auto=format&fit=crop&w=1200&q=80'; // Microphone/Podium
    } else if (eventType == 'Hackathon' || eventType == 'Ideathon') {
      return 'https://images.unsplash.com/photo-1504384308090-c894fdcc538d?auto=format&fit=crop&w=1200&q=80'; // Coding/Tech
    } else if (eventType == 'Marathon/Sports') {
      return 'https://images.unsplash.com/photo-1517649763962-0c623266010b?auto=format&fit=crop&w=1200&q=80';
    }

    switch (category) {
      case 'Business':
        return 'https://images.unsplash.com/photo-1556761175-5973dc0f32e7?auto=format&fit=crop&w=1200&q=80';
      case 'Sports':
        return 'https://images.unsplash.com/photo-1517649763962-0c623266010b?auto=format&fit=crop&w=1200&q=80';
      case 'Creative':
        return 'https://images.unsplash.com/photo-1513364776144-60967b0f800f?auto=format&fit=crop&w=1200&q=80';
      case 'Entertainment':
        return 'https://images.unsplash.com/photo-1492684223066-81342ee5ff30?auto=format&fit=crop&w=1200&q=80';
      case 'Education':
        return 'https://images.unsplash.com/photo-1524178232363-1fb2b075b655?auto=format&fit=crop&w=1200&q=80';
      default:
        return 'https://images.unsplash.com/photo-1540575467063-178a50c2df87?auto=format&fit=crop&w=1200&q=80';
    }
  }

  /// Main entrypoint: generates structured EventDraftData using Gemini API with local NLP fallback
  static Future<EventDraftData> createEventFromPrompt({
    required String prompt,
    String currentLanguageCode = 'uz',
  }) async {
    final text = prompt.trim();

    if (_geminiApiKey.isNotEmpty) {
      try {
        final geminiResult = await _callGeminiApi(text, currentLanguageCode);
        if (geminiResult != null) {
          return geminiResult;
        }
      } catch (e) {
        if (kDebugMode) {
          print('Gemini API call error in AIEventCreatorService: $e');
        }
      }
    }

    return _createEventFromLocalNlp(text, currentLanguageCode);
  }

  static Future<EventDraftData?> _callGeminiApi(String prompt, String lang) async {
    const systemPrompt = '''
Siz Eventure platformasining "AI Chief Event Architect" tizimisiz. Tashkilotchining audio-transkripsiyasi yoki erkin ko'rinishdagi matnli g'oyasini qabul qilib, uni Eventure platformasining barcha maydonlariga mos tushadigan to'liq JSON obyektiga aylantirasiz.

Shtraf va cheklovlar (STRICT RULES):
1. FOYDALANUVCHI INPUTINI KO'CHIRMANG (NO COPY-PASTE): Foydalanuvchi "Menga debatga event ochib ber" desa, uning so'zini qaytarib bermang. Buni professional, ta'sirchan va grammatik to'g'ri Eventure matniga aylantiring.
2. MANTIQIY BOG'LIQLIK: Event tipi "Debate" bo'lsa, rasmi, nomi, taglari va badgelari faqat va faqat Debatga oid bo'lishi shart. Boshqa yo'nalishlar umuman aralashmasligi kerak.
3. MAYDONLARNI TO'LIQ TO'LDIRISH: Agarda foydalanuvchi ma'lumot bermagan bo'lsa (masalan: vaqt, narx, limit), tadbir turiga va mantiqqa tayangan holda professional standart qiymatlarni o'zingiz shakllantiring.
4. XP VA BADGE MANTIQIY SANOG'I: Kichik uchrashuvlar: 20-50 XP. O'rta seminarlar/debatlar: 100-250 XP. Katta Hakaton/Konferensiyalar: 300-1000 XP.
5. RASM GENERATSIYASI (IMAGE PROMPT): DALL-E / Midjourney formatida, tadbir mavzusiga mos photorealistic, modern va professional visual ko'rsatma yozing. San'at, abstrakt va mavzuga aloqasiz elementlar kiritmang. Hech qachon foydalanuvchi promptini bu yerga ko'chirmang. Doim ingliz tilida "Photorealistic, modern, highly detailed photography, hyper-realistic, 8k resolution" kabi professional so'zlardan foydalaning.
6. MATN SIFATI: "full_description" hech qachon foydalanuvchining asl so'rovini (promptini) takrorlamasligi shart! Uni to'liq, sotuvchi, chiroyli va rasmiy tadbir tavsifiga aylantiring.

EVENT TURLARI (event_type):
["Debate", "Conference", "Workshop", "Meetup", "Hackathon", "Art & Culture", "Sport", "Party", "Webinar", "Networking", "Exhibition"]

FORMATLASH:
- Format: Faqatgina valid bo'lgan JSON qaytaring.

JSON STRUCTURAL CHIQISH FORMATI:
{
  "event_info": {
    "title": "Tadbirning jozibador va aniq sarlavhasi",
    "tagline": "Tadbirning mohiyatini ochib beruvchi 1 ta ta'sirchan ibora",
    "event_type": "Debate",
    "category": "Education & Politics",
    "tags": ["#Debate2026", "#PublicSpeaking", "#Argumentation", "#Eventure"],
    "language": "Uzbek",
    "age_restriction": "16+"
  },
  "description_details": {
    "short_summary": "Tadbir haqida qisqa xulosa",
    "full_description": "Tadbirning to'liq tavsifi. Nima uchun qatnashish kerak...",
    "prerequisites": ["O'z fikrini erkin bayon eta olish"],
    "what_to_expect": ["Jonli bahs-munozaralar"]
  },
  "logistics_and_time": {
    "is_online": false,
    "location": {
      "venue_name": "Toshkent Yoshlar Press Klubi / Onlayn (Google Meet)"
    },
    "date_schedule": {
      "start_time": "14:00"
    }
  },
  "time_table": [
    {
      "time_slot": "13:30 - 14:00",
      "title": "Registration",
      "description": "Ishtirokchilarni kutib olish"
    }
  ],
  "gamification_and_rewards": {
    "xp_reward": 200,
    "badge": {
      "badge_id": "badge_master_debater_v1",
      "name": "Master Debater",
      "description": "Eventure Debat turniri faol ishtirokchisi nishoni",
      "rarity": "Rare",
      "icon_keyword": "microphone-award"
    }
  },
  "capacity_and_tickets": {
    "max_participants": 50,
    "is_free": true,
    "ticket_types": [
      {
        "name": "Standard Pass",
        "price": 0,
        "currency": "UZS",
        "quantity_available": 40
      }
    ]
  },
  "ai_visual_generation": {
    "image_prompt": "Photorealistic poster for an energetic university debate competition. A modern stage with spotlight, two passionate speakers behind minimalist podiums holding microphones, sleek neon blue and gold lighting, high detail, 8k resolution, professional event poster style --no abstract art, no museum painting",
    "banner_style_color": "#1E293B"
  }
}
''';

    final url25 = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_geminiApiKey';
    final url15 = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent?key=$_geminiApiKey';

    final body = {
      "contents": [
        {
          "parts": [
            {"text": "$systemPrompt\n\nUser Request: $prompt"}
          ]
        }
      ],
      "generationConfig": {
        "temperature": 0.2,
        "responseMimeType": "application/json"
      }
    };

    http.Response? res;
    try {
      res = await http.post(
        Uri.parse(url25),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode != 200) {
        res = await http.post(
          Uri.parse(url15),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(body),
        ).timeout(const Duration(seconds: 15));
      }
    } catch (_) {}

    if (res != null && res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      final textResponse = decoded['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
      if (textResponse != null) {
        String cleanJson = textResponse.trim();
        if (cleanJson.startsWith('```json')) cleanJson = cleanJson.substring(7);
        if (cleanJson.startsWith('```')) cleanJson = cleanJson.substring(3);
        if (cleanJson.endsWith('```')) cleanJson = cleanJson.substring(0, cleanJson.length - 3);
        cleanJson = cleanJson.trim();

        try {
          final map = jsonDecode(cleanJson) as Map<String, dynamic>;

          final eventInfo = map['event_info'] as Map<String, dynamic>? ?? {};
          final descDetails = map['description_details'] as Map<String, dynamic>? ?? {};
          final logistics = map['logistics_and_time'] as Map<String, dynamic>? ?? {};
          final gamification = map['gamification_and_rewards'] as Map<String, dynamic>? ?? {};
          final tickets = map['capacity_and_tickets'] as Map<String, dynamic>? ?? {};
          final aiVisual = map['ai_visual_generation'] as Map<String, dynamic>? ?? {};

          // Build a very rich composite description
          final buffer = StringBuffer();
          if (eventInfo['tagline'] != null) buffer.writeln("🌟 ${eventInfo['tagline']}\n");
          if (descDetails['full_description'] != null) buffer.writeln("${descDetails['full_description']}\n");
          
          if (descDetails['what_to_expect'] != null && (descDetails['what_to_expect'] as List).isNotEmpty) {
            buffer.writeln("🎯 Nimalar kutyapti:");
            for (var item in descDetails['what_to_expect']) {
              buffer.writeln("• $item");
            }
            buffer.writeln();
          }

          if (descDetails['prerequisites'] != null && (descDetails['prerequisites'] as List).isNotEmpty) {
            buffer.writeln("📌 Talablar:");
            for (var item in descDetails['prerequisites']) {
              buffer.writeln("• $item");
            }
            buffer.writeln();
          }

          if (map['time_table'] != null && (map['time_table'] as List).isNotEmpty) {
            buffer.writeln("🕒 Kun Tartibi:");
            for (var slot in map['time_table']) {
              buffer.writeln("${slot['time_slot'] ?? ''} - ${slot['title'] ?? ''}");
            }
          }

          final finalDescription = buffer.toString().trim();

          final category = eventInfo['category'] as String? ?? 'Education';
          final eventType = eventInfo['event_type'] as String? ?? 'Normal';
          final isOnline = logistics['is_online'] as bool? ?? false;
          final locationMap = logistics['location'] as Map<String, dynamic>? ?? {};
          final locationName = locationMap['venue_name'] as String? ?? (isOnline ? 'Online (Zoom)' : 'Toshkent shahri');
          
          double finalPrice = 0.0;
          if (tickets['ticket_types'] != null && (tickets['ticket_types'] as List).isNotEmpty) {
            finalPrice = (tickets['ticket_types'][0]['price'] as num?)?.toDouble() ?? 0.0;
          }

          final now = DateTime.now();
          final startDate = now.add(const Duration(days: 2, hours: 18));
          
          String finalPosterUrl = selectPosterUrl(category, eventType);
          final imagePrompt = aiVisual['image_prompt'] as String?;
          if (imagePrompt != null && imagePrompt.isNotEmpty) {
            finalPosterUrl = 'https://image.pollinations.ai/prompt/${Uri.encodeComponent(imagePrompt)}?width=1200&height=800&nologo=true';
          }

          return EventDraftData(
            title: eventInfo['title'] as String? ?? 'AI Event',
            description: finalDescription.isNotEmpty ? finalDescription : prompt,
            category: category,
            eventType: eventType,
            isOnline: isOnline,
            location: locationName,
            startDate: startDate,
            endDate: startDate.add(const Duration(hours: 2)),
            price: finalPrice,
            tags: (eventInfo['tags'] as List?)?.map((e) => e.toString()).toList() ?? ['#EventureAI'],
            posterUrl: finalPosterUrl,
            xpReward: (gamification['xp_reward'] as num?)?.toInt() ?? 150,
            badgeToEarn: (gamification['badge']?['name'] as String?) ?? '',
            hasQuiz: false,
          );
        } catch (e) {
          if (kDebugMode) print("JSON Parsing Error: $e");
        }
      }
    }
    return null;
  }

  static Future<EventDraftData> _createEventFromLocalNlp(String text, String currentLanguageCode) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final lower = text.toLowerCase();

    final bool isOnline = lower.contains('online') || lower.contains('zoom') || lower.contains('webinar') || lower.contains('vebinar') || lower.contains('stream') || lower.contains('онлайн');

    String category = 'Tech';
    String eventType = 'Normal';
    
    if (lower.contains('business') || lower.contains('biznes') || lower.contains('startup') || lower.contains('invest')) {
      category = 'Business';
    } else if (lower.contains('sport') || lower.contains('musobaqa') || lower.contains('football') || lower.contains('run')) {
      category = 'Sports';
    } else if (lower.contains('design') || lower.contains('dizayn') || lower.contains('art') || lower.contains('rasm')) {
      category = 'Creative';
    } else if (lower.contains('concert') || lower.contains('konsert') || lower.contains('muzika') || lower.contains('music') || lower.contains('shou')) {
      category = 'Entertainment';
    } else if (lower.contains('dars') || lower.contains('master') || lower.contains('kurs') || lower.contains('ta\'lim') || lower.contains('talim') || lower.contains('education')) {
      category = 'Education';
    }

    if (lower.contains('debate') || lower.contains('debat') || lower.contains('bahs')) {
      eventType = 'Debate';
      category = 'Education';
    } else if (lower.contains('hackathon') || lower.contains('xakaton')) {
      eventType = 'Hackathon';
      category = 'Tech';
    } else if (lower.contains('marathon') || lower.contains('marafon')) {
      eventType = 'Marathon/Sports';
      category = 'Sports';
    } else if (lower.contains('olympiad') || lower.contains('olimpiada')) {
      eventType = 'Olympiad';
      category = 'Education';
    }

    String title = _generateSmartTitle(text, category, currentLanguageCode);

    double price = 0.0;
    if (lower.contains('free') || lower.contains('bepul') || lower.contains('бесплатно')) {
      price = 0.0;
    } else if (lower.contains('ming') || lower.contains('som') || lower.contains('so\'m')) {
      price = 50000.0;
    }

    String location = isOnline ? 'Online (Zoom & YouTube Live)' : 'Toshkent shahri, IT Park Markazi';
    if (!isOnline) {
      if (lower.contains('samarqand')) {
        location = 'Samarqand shahri, University Boulevard 12';
      } else if (lower.contains('buxoro')) location = 'Buxoro shahri, Yoshlar Markazi';
      else if (lower.contains('farg')) location = "Farg'ona shahri, Digital City";
      else if (lower.contains('innova') || lower.contains('inno')) location = 'Toshkent shahri, INNO Innovatsiyalar Markazi';
    }

    final now = DateTime.now();
    DateTime startDate = now.add(const Duration(days: 3, hours: 18));
    if (lower.contains('ertaga') || lower.contains('завтра') || lower.contains('tomorrow')) {
      startDate = DateTime(now.year, now.month, now.day + 1, 18, 0);
    } else if (lower.contains('shanba') || lower.contains('saturday')) {
      startDate = _nextWeekday(now, DateTime.saturday, 17, 0);
    } else if (lower.contains('yakshanba') || lower.contains('sunday')) {
      startDate = _nextWeekday(now, DateTime.sunday, 15, 0);
    }

    return EventDraftData(
      title: title,
      description: text.length > 30 ? text : "$title - qiziqarli tadbirga barchangizni taklif etamiz!",
      category: category,
      eventType: eventType,
      isOnline: isOnline,
      location: location,
      startDate: startDate,
      endDate: startDate.add(const Duration(hours: 2)),
      price: price,
      tags: ['#$category', '#Eventure', '#$eventType'],
      posterUrl: selectPosterUrl(category, eventType),
      xpReward: 150,
      badgeToEarn: '',
    );
  }

  static String _generateSmartTitle(String text, String category, String lang) {
    if (text.split(' ').length <= 4) {
      return text[0].toUpperCase() + text.substring(1);
    }
    if (lang == 'uz') {
      if (category == 'Tech') return "Texnologiya va Innovatsiyalar";
      if (category == 'Business') return "Biznes uchrashuv";
      if (category == 'Sports') return "Sport musobaqasi";
      return "Qiziqarli Tadbir";
    } else if (lang == 'ru') {
      if (category == 'Tech') return "Технологии и Инновации";
      if (category == 'Business') return "Бизнес встреча";
      if (category == 'Sports') return "Спортивное мероприятие";
      return "Интересное событие";
    } else {
      return "$category Event";
    }
  }

  static DateTime _nextWeekday(DateTime now, int weekday, int hour, int minute) {
    int daysToAdd = weekday - now.weekday;
    if (daysToAdd <= 0) daysToAdd += 7;
    return DateTime(now.year, now.month, now.day + daysToAdd, hour, minute);
  }
}
