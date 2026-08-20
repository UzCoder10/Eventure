import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/event.dart';
import '../../core/services/firestore_service.dart';
import '../../core/services/firebase_auth_service.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/eventure_image.dart';

class RegistrationFormScreen extends StatefulWidget {
  final Event event;
  const RegistrationFormScreen({super.key, required this.event});

  @override
  State<RegistrationFormScreen> createState() => _RegistrationFormScreenState();
}

class _RegistrationFormScreenState extends State<RegistrationFormScreen> {
  final Map<String, TextEditingController> _answers = {};
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    for (var q in widget.event.registrationQuestions) {
      _answers[q] = TextEditingController();
    }
  }

  @override
  void dispose() {
    for (var ctrl in _answers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _submitForm() async {
    // Validate that no required question is left blank
    for (var controller in _answers.values) {
      if (controller.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).get('fillAllFields')), backgroundColor: Colors.red),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      final user = context.read<FirebaseAuthService>().currentUser;
      if (user == null) return;

      final Map<String, String> finalAnswers = {};
      for (var entry in _answers.entries) {
        finalAnswers[entry.key] = entry.value.text.trim();
      }

      await context.read<FirestoreService>().registerForEvent(widget.event.id, user.uid, finalAnswers);
      
      if (!mounted) return;
      context.pop(true); // Return 'true' to signify success
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${AppLocalizations.of(context).get('anErrorOccurred')} $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 250,
            pinned: true,
            backgroundColor: colorScheme.surface,
            iconTheme: IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              title: Text(l.get('questionnaire'), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(blurRadius: 10, color: Colors.black54)])),
              background: Stack(
                fit: StackFit.expand,
                children: [
                   buildEventureImage(
                    imageUrl: widget.event.imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: Container(color: colorScheme.primary),
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.event.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(l.get('questionnaireDesc'), style: TextStyle(fontSize: 15, color: Colors.grey.shade600)),
                  const SizedBox(height: 32),
                  ...widget.event.registrationQuestions.map((q) => Padding(
                    padding: const EdgeInsets.only(bottom: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(q, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _answers[q],
                          minLines: 1,
                          maxLines: 5,
                          decoration: InputDecoration(
                            hintText: l.get('yourAnswer'),
                            filled: true,
                            fillColor: colorScheme.surface,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: colorScheme.primary, width: 2)),
                          ),
                        ),
                      ],
                    ),
                  )),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitForm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(l.get('submit'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
