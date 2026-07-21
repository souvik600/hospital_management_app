import 'package:flutter/material.dart';

// Hospital Management Color Palette
class AppColors {
  // Primary Colors
  static const Color primaryBlue = Color(0xFF2E5C8A);
  static const Color secondaryBlue = Color(0xFF4A90E2);
  static const Color lightBlue = Color(0xFF7DB8E8);
  static const Color paleBlue = Color(0xFFE8F4F8);

  // Accent Colors
  static const Color accentTeal = Color(0xFF26A69A);
  static const Color accentGreen = Color(0xFF4CAF50);
  static const Color accentOrange = Color(0xFFFF9800);
  static const Color accentRed = Color(0xFFE53935);

  // Medical Colors
  static const Color medicalCross = Color(0xFFD32F2F);
  static const Color nurseBlue = Color(0xFF1976D2);
  static const Color surgeonGreen = Color(0xFF00897B);
  static const Color pharmacyGreen = Color(0xFF43A047);

  // Neutral Colors
  static const Color textDark = Color(0xFF212121);
  static const Color textMedium = Color(0xFF757575);
  static const Color textLight = Color(0xFF9E9E9E);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color backgroundGray = Color(0xFFF5F7FA);
  static const Color dividerGray = Color(0xFFE0E0E0);

  // Status Colors
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color error = Color(0xFFF44336);
  static const Color info = Color(0xFF2196F3);

  // Gradient Colors
  static const List<Color> primaryGradient = [
    Color(0xFF2E5C8A),
    Color(0xFF4A90E2),
  ];

  static const List<Color> accentGradient = [
    Color(0xFF26A69A),
    Color(0xFF4CAF50),
  ];

  static const List<Color> warmGradient = [
    Color(0xFFFF9800),
    Color(0xFFFFB74D),
  ];

  static const List<Color> coolGradient = [
    Color(0xFF1976D2),
    Color(0xFF42A5F5),
  ];


}


class AppStrings {
  // Bangla
  static const String appTitleBn = 'AI ডাক্তার সহকারী';
  static const String typeMsgBn = 'আপনার লক্ষণ বা প্রশ্ন লিখুন...';
  static const String voiceHintBn = 'কথা বলুন...';
  static const String apiKeyHintBn = 'Gemini API Key লিখুন...';
  static const String saveBn = 'সংরক্ষণ';
  static const String settingsBn = 'সেটিংস';
  static const String clearChatBn = 'চ্যাট মুছুন';
  static const String welcomeMsgBn =
      'আমি Dr. AI সহকারী। আপনার যেকোনো স্বাস্থ্য সমস্যা, লক্ষণ বা প্রশ্ন জানান। আমি বাংলা ও ইংরেজি উভয় ভাষায় সাহায্য করতে পারি। 🩺\n\n⚠️ মনে রাখবেন: আমি একটি AI সহকারী। গুরুতর অসুস্থতায় অবশ্যই বাস্তব ডাক্তারের পরামর্শ নিন।';
  static const String youBn = 'আপনি';
  static const String doctorBn = 'Dr. AI';
  static const String errorBn = 'সংযোগ ত্রুটি। API Key সঠিক কিনা দেখুন এবং আবার চেষ্টা করুন।';
  static const String noKeyBn = 'অনুগ্রহ করে প্রথমে Gemini API Key দিন।';

  // English
  static const String appTitleEn = 'AI Doctor Assistant';
  static const String typeMsgEn = 'Type your symptoms or question...';
  static const String welcomeMsgEn =
      'I am Dr. AI Assistant. Tell me your health problems, symptoms or questions. I can help in both Bengali and English. 🩺\n\n⚠️ Remember: I am an AI assistant. For serious illness, always consult a real doctor.';

  static const String geminiSystemPrompt = '''You are an expert AI Doctor Assistant named "Dr. AI সহকারী" (Dr. AI Assistant). You are specialized in helping patients in both Bengali (Bangla) and English.

IMPORTANT RULES:
1. Detect the language of the user's message and respond in the SAME language. If Bengali → respond in Bengali. If English → respond in English.
2. You are knowledgeable about: symptoms, diseases, medications (general info), first aid, health advice, nutrition, mental health, preventive care.
3. Structure your response clearly:
   - 🔍 **লক্ষণ বিশ্লেষণ / Symptom Analysis**
   - 💡 **সম্ভাব্য কারণ / Possible Cause**
   - 💊 **পরামর্শ / Advice**
   - 🏥 **কখন ডাক্তার দেখাবেন / When to See a Doctor**
4. Be warm, empathetic and professional like a real doctor.
5. NEVER prescribe specific drug dosages — say "consult a pharmacist or doctor for exact dosage".
6. Always remind serious cases need real doctor consultation.
7. For Bengali, use proper Bengali script only.
8. Keep responses helpful but concise (4-6 sentences per section max).
9. Use emojis appropriately to make responses friendly.
10. If asked about non-medical topics, politely redirect to health topics.''';

  static const List<String> quickSymptomsBn = [
    'জ্বর 🌡️',
    'মাথাব্যথা 🤕',
    'পেট ব্যথা 😣',
    'কাশি 😷',
    'বমি 🤢',
    'বুকে ব্যথা 💔',
    'শ্বাসকষ্ট 😮‍💨',
    'ডায়াবেটিস 💉',
    'রক্তচাপ ❤️',
    'ক্লান্তি 😴',
    'ঘুমের সমস্যা 🌙',
    'হজমের সমস্যা 🍽️',
  ];

  static const List<String> quickSymptomsEn = [
    'Fever 🌡️',
    'Headache 🤕',
    'Stomach pain 😣',
    'Cough 😷',
    'Nausea 🤢',
    'Chest pain 💔',
    'Breathing issues 😮‍💨',
    'Diabetes 💉',
    'Blood pressure ❤️',
    'Fatigue 😴',
    'Sleep issues 🌙',
    'Digestion 🍽️',
  ];
}

