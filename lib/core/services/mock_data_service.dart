import 'package:flutter/foundation.dart';
import '../models/event.dart';

class MockDataService extends ChangeNotifier {
  bool isLoading = true;

  MockDataService() {
    _load();
  }

  Future<void> _load() async {
    await Future.delayed(const Duration(seconds: 2));
    isLoading = false;
    notifyListeners();
  }

  final List<Event> _events = [
    // 1-5
    Event(id: '1', title: 'Xorazm Tech Summit', date: DateTime.now().add(const Duration(days: 5)), location: 'Xorazm', category: 'IT & Technology', isOnline: false, description: 'Join the biggest tech gathering in Xorazm.', expPoints: 300, badgeToEarn: 'Tech Pioneer', technicalSkills: ['C++', 'AI', 'Networking'], schedule: ['09:00 - Keynote', '11:00 - Hackathon start'], organizerInfo: 'Xorazm Tech Hub'),
    Event(id: '2', title: 'National Debate Championship', date: DateTime.now().add(const Duration(days: 12)), location: 'Toshkent', category: 'Education & Science', isOnline: false, description: 'A platform to show your debate skills.', expPoints: 500, badgeToEarn: 'Master Debater', technicalSkills: ['Public Speaking', 'Logic'], schedule: ['10:00 - Opening', '12:00 - First Round'], organizerInfo: 'Uzbekistan Debate Society'),
    Event(id: '3', title: 'Aral Sea Volunteering', date: DateTime.now().add(const Duration(days: 20)), location: 'Nukus', category: 'Volunteering & Community', isOnline: false, description: 'Help plant trees and restore the ecosystem.', expPoints: 200, badgeToEarn: 'Eco Warrior', technicalSkills: ['Environment', 'Teamwork'], schedule: ['08:00 - Briefing', '09:00 - Planting'], organizerInfo: 'EcoUz'),
    Event(id: '4', title: 'Online Coding Bootcamp', date: DateTime.now().add(const Duration(days: 2)), location: 'Online', category: 'IT & Technology', isOnline: true, description: 'Learn Flutter from scratch.', expPoints: 150, badgeToEarn: 'Code Apprentice', technicalSkills: ['Flutter', 'Dart'], schedule: ['18:00 - Intro', '19:00 - Widgets'], organizerInfo: 'Global IT'),
    Event(id: '5', title: 'Bukhara Flutter Bootcamp', date: DateTime.now().add(const Duration(days: 15)), location: 'Buxoro', category: 'IT & Technology', isOnline: false, description: 'Intensive Flutter development bootcamp.', expPoints: 400, badgeToEarn: 'Flutter Dev', technicalSkills: ['Flutter', 'Dart', 'State Management'], schedule: ['09:00 - UI Building', '14:00 - State Provider'], organizerInfo: 'Bukhara Digital'),
    // 6-10
    Event(id: '6', title: 'Python Hackathon', date: DateTime.now().add(const Duration(days: 8)), location: 'Jizzax', category: 'IT & Technology', isOnline: false, description: 'Solve real-world problems with Python.', expPoints: 350, badgeToEarn: 'Pythonista', technicalSkills: ['Python', 'Data Science', 'AI'], schedule: ['10:00 - Problem Intro', '11:00 - Coding Starts'], organizerInfo: 'Jizzakh IT Park'),
    Event(id: '7', title: 'WRO Regional Qualifiers', date: DateTime.now().add(const Duration(days: 25)), location: 'Namangan', category: 'IT & Technology', isOnline: false, description: 'World Robot Olympiad regional games.', expPoints: 500, badgeToEarn: 'Robo Champ', technicalSkills: ['Robotics', 'C++', 'Engineering'], schedule: ['08:00 - Check-in', '10:00 - Round 1'], organizerInfo: 'Namangan Edu'),
    Event(id: '8', title: 'Arduino Workshop', date: DateTime.now().add(const Duration(days: 30)), location: 'Surxondaryo', category: 'IT & Technology', isOnline: false, description: 'Learn to build IoT devices.', expPoints: 200, badgeToEarn: 'IoT Builder', technicalSkills: ['Arduino', 'Electronics'], schedule: ['10:00 - Intro to IoT', '13:00 - Practice'], organizerInfo: 'Termez Makers'),
    Event(id: '9', title: 'IELTS Mock Exams', date: DateTime.now().add(const Duration(days: 4)), location: 'Navoiy', category: 'Education & Science', isOnline: false, description: 'Practice for your IELTS exam.', expPoints: 100, badgeToEarn: 'English Pro', technicalSkills: ['English', 'Listening', 'Writing'], schedule: ['09:00 - Reading/Listening', '11:00 - Writing'], organizerInfo: 'Navoi Language Center'),
    Event(id: '10', title: 'Guliston Debate League', date: DateTime.now().add(const Duration(days: 14)), location: 'Sirdaryo', category: 'Education & Science', isOnline: false, description: 'Regional youth debate competition.', expPoints: 300, badgeToEarn: 'Silver Speaker', technicalSkills: ['Public Speaking', 'Critical Thinking'], schedule: ['14:00 - Match 1', '16:00 - Match 2'], organizerInfo: 'Sirdaryo Youth Union'),
    // 11-15
    Event(id: '11', title: 'Web Design Masterclass', date: DateTime.now().add(const Duration(days: 6)), location: 'Andijon', category: 'Art & Culture', isOnline: false, description: 'UI/UX basics and advanced Figma.', expPoints: 250, badgeToEarn: 'UI Designer', technicalSkills: ['Figma', 'UI/UX'], schedule: ['09:00 - Basics', '14:00 - Prototyping'], organizerInfo: 'Andijan Creatives'),
    Event(id: '12', title: 'Qashqadaryo Chess Cup', date: DateTime.now().add(const Duration(days: 18)), location: 'Qashqadaryo', category: 'Sport & Health', isOnline: false, description: 'Regional chess tournament.', expPoints: 300, badgeToEarn: 'Grandmaster', technicalSkills: ['Strategy', 'Logic'], schedule: ['09:00 - Registration', '10:00 - Tournament Starts'], organizerInfo: 'Qashqadaryo Chess Fed'),
    Event(id: '13', title: 'Startup Pitch Fest', date: DateTime.now().add(const Duration(days: 22)), location: 'Toshkent', category: 'Business & Startups', isOnline: false, description: 'Pitch your startup to top investors.', expPoints: 450, badgeToEarn: 'Entrepreneur', technicalSkills: ['Pitching', 'Business', 'Public Speaking'], schedule: ['10:00 - Opening', '11:00 - Pitches'], organizerInfo: 'Tech Valley'),
    Event(id: '14', title: 'Samarqand Tech Week', date: DateTime.now().add(const Duration(days: 35)), location: 'Samarqand', category: 'IT & Technology', isOnline: false, description: 'A week long tech festival.', expPoints: 500, badgeToEarn: 'Tech Star', technicalSkills: ['Various IT Skills'], schedule: ['All Week Events', 'Closing Ceremony'], organizerInfo: 'Samarqand Tech Center'),
    Event(id: '15', title: 'Medical Volunteering', date: DateTime.now().add(const Duration(days: 10)), location: 'Farg\'ona', category: 'Volunteering & Community', isOnline: false, description: 'Help in local rural clinics.', expPoints: 200, badgeToEarn: 'Caregiver', technicalSkills: ['First Aid', 'Care'], schedule: ['08:00 - Briefing', '09:00 - Station Deployment'], organizerInfo: 'Health NGO'),
    // 16-20
    Event(id: '16', title: 'AI Ethics Debate', date: DateTime.now().add(const Duration(days: 7)), location: 'Online', category: 'Education & Science', isOnline: true, description: 'Discussing the future and ethics of AI.', expPoints: 150, badgeToEarn: 'Ethics Thinker', technicalSkills: ['AI', 'Philosophy', 'Debate'], schedule: ['19:00 - Panel 1', '20:30 - Open Mic'], organizerInfo: 'Future Thinkers'),
    Event(id: '17', title: 'Agri-Tech Hackathon', date: DateTime.now().add(const Duration(days: 40)), location: 'Xorazm', category: 'IT & Technology', isOnline: false, description: 'Innovate agriculture via technology.', expPoints: 400, badgeToEarn: 'Agri Innovator', technicalSkills: ['IoT', 'Data Analysis'], schedule: ['Day 1 - Ideation', 'Day 2 - Hacking'], organizerInfo: 'Urgench Tech'),
    Event(id: '18', title: 'University Basketball', date: DateTime.now().add(const Duration(days: 5)), location: 'Buxoro', category: 'Sport & Health', isOnline: false, description: 'Inter-university basketball championship.', expPoints: 100, badgeToEarn: 'Athlete', technicalSkills: ['Teamwork', 'Sports'], schedule: ['15:00 - Game 1', '17:00 - Final'], organizerInfo: 'Student Union'),
    Event(id: '19', title: 'Traditional Arts Fest', date: DateTime.now().add(const Duration(days: 16)), location: 'Samarqand', category: 'Art & Culture', isOnline: false, description: 'Celebrate national arts and crafts.', expPoints: 150, badgeToEarn: 'Cultural Preserver', technicalSkills: ['Crafts', 'History'], schedule: ['10:00 - Exhibition', '14:00 - Workshops'], organizerInfo: 'Ministry of Culture'),
    Event(id: '20', title: 'Cybersecurity Bootcamp', date: DateTime.now().add(const Duration(days: 28)), location: 'Toshkent', category: 'IT & Technology', isOnline: false, description: 'Learn ethical hacking and network defense.', expPoints: 450, badgeToEarn: 'Cyber Sentinel', technicalSkills: ['Cybersecurity', 'Networking'], schedule: ['09:00 - Basics', '14:00 - Advanced'], organizerInfo: 'CyberUz'),
  ];

  List<Event> get events => _events;

  void toggleApply(String id) {
    final index = _events.indexWhere((e) => e.id == id);
    if (index != -1) {
      _events[index].isApplied = !_events[index].isApplied;
      notifyListeners();
    }
  }
}
