import 'package:flutter/material.dart';
import 'package:mm/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:mm/features/outfits/presentation/widgets/outfit_ui.dart';

class LegalPage extends StatelessWidget {
  final String eyebrow;
  final String title;
  final List<(String, String)> sections;

  const LegalPage({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.sections,
  });

  @override
  Widget build(BuildContext context) {
    return AuthBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                child: OutfitPageHeader(
                  eyebrow: eyebrow,
                  title: title,
                  onBack: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    GlassPanel(
                      radius: 28,
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (heading, body) in sections) ...[
                            Text(
                              heading,
                              style: const TextStyle(
                                fontFamily: 'serif',
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: AuthColors.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              body,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: AuthColors.ink,
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Center(
                      child: Text(
                        'Last updated: October 2026',
                        style: TextStyle(fontSize: 12, color: AuthColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LegalTexts {
  static const terms = <(String, String)>[
    (
    "1. Using the app",
    "Smart Wardrobe helps you organize your clothes, build outfits and plan what to wear. By creating an account you agree to these terms. If you do not agree, please do not use the app."
    ),
    (
    "2. Your account",
    "You are responsible for the information you provide and for keeping your password secure. Please use accurate details and do not share your account with others."
    ),
    (
    "3. Your content",
    "The photos and information you add (clothes, outfits, avatar photos, posts) stay yours. You allow the app to store and process them in order to provide its features. Only upload content you have the right to use, and do not upload anything illegal, offensive or private to someone else."
    ),
    (
    "4. AI features",
    "Outfit suggestions, clothing analysis and virtual try-on are generated automatically by AI. Results may be inaccurate or look different from reality, so please treat them as inspiration, not as guarantees."
    ),
    (
    "5. Community",
    "Looks you publish can be seen by other users according to your privacy settings. Please be respectful: harassment, spam and inappropriate content are not allowed, and such content may be removed or accounts restricted."
    ),
    (
    "6. Deleting your account",
    "You can delete your account at any time in Settings. This permanently removes your account and your data."
    ),
    (
    "7. Changes and contact",
    "These terms may be updated as the app evolves. Questions: sevcovapolina4@gmail.com."
    ),
  ];

  static const privacy = <(String, String)>[
    (
    "1. What we collect",
    "Account details (name, username, email), profile details you give during setup (date of birth, gender, style preferences), photos you upload (clothes, face and body photos for your avatar), your outfits and calendar entries, and the posts, likes, comments and follows you create."
    ),
    (
    "2. How we use it",
    "To run the app: show your closet, build outfits, plan your week, create your avatar and virtual try-on, and power the community. We do not sell your data and we do not show ads."
    ),
    (
    "3. Who processes it",
    "Your account and data are stored with Supabase (database, authentication and file storage). When you use AI features, the relevant photos and item details are sent to Google's Gemini API to generate the result."
    ),
    (
    "4. What other people see",
    "Only looks you choose to publish are visible to others. Your date of birth, gender, email and closet are never shown to other users. Your public profile shows your name, username and face photo."
    ),
    (
    "5. Permissions",
    "Camera and photo access are used to add clothes and avatar photos. Location, if you allow it, is used to suggest outfits that fit the local weather. Notifications, if you enable them, are used for reminders and tips. You can change any permission in your system settings."
    ),
    (
    "6. Security",
    "Data is sent over encrypted connections, and access rules make sure users can only read and change their own data. No system is perfectly secure, so please use a strong password and consider enabling biometric unlock."
    ),
    (
    "7. Your choices",
    "You can edit your profile, change or remove your photos, and delete your account in Settings. Deleting your account permanently removes your data, including uploaded photos."
    ),
    (
    "8. Contact",
    "Questions about privacy: sevcovapolina4@gmail.com."
    ),
  ];
}