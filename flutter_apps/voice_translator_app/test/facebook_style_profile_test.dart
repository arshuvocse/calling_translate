import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voice_translator_app/src/app_state.dart';
import 'package:voice_translator_app/src/models.dart';
import 'package:voice_translator_app/src/models/user_profile_details.dart';
import 'package:voice_translator_app/src/screens/profile/about_me_bottom_sheet.dart';
import 'package:voice_translator_app/src/screens/profile/contact_basic_info_screen.dart';
import 'package:voice_translator_app/src/screens/profile/detailed_about_screen.dart';
import 'package:voice_translator_app/src/screens/profile/edit_profile_screen.dart';
import 'package:voice_translator_app/src/screens/profile/social_links_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('UserProfileDetails Model Tests', () {
    test('default construction & JSON serialization', () {
      final details = UserProfileDetails(name: 'Babu Sarder');
      expect(details.name, 'Babu Sarder');
      expect(details.gender, 'Female');
      expect(details.profileCategory, 'Student');
      expect(details.socialLinks.containsKey('facebook'), true);

      final json = details.toJson();
      expect(json['name'], 'Babu Sarder');
      expect(json['gender'], 'Female');

      final extra = details.toExtraDataJson();
      expect(extra['relationshipStatus'], 'Single');
      expect(extra['education'], 'Dhaka University');
    });

    test('fromAppUser correctly populates details', () {
      final user = AppUser(
        id: 'u100',
        displayName: 'Test Explorer',
        email: 'test@example.com',
        preferredSourceLanguage: 'bn-BD',
        preferredTargetLanguage: 'en-US',
        profession: 'Software Engineer',
        company: 'Google Deepmind',
        bio: 'Coding the future',
      );

      final details = UserProfileDetails.fromAppUser(user);
      expect(details.name, 'Test Explorer');
      expect(details.email, 'test@example.com');
      expect(details.profileCategory, 'Software Engineer');
      expect(details.work, 'Google Deepmind');
      expect(details.bio, 'Coding the future');
    });

    test('local save and load operates correctly with SharedPreferences', () async {
      final details = UserProfileDetails(
        name: 'Jane Doe',
        currentAddress: 'Gulshan 2, Dhaka',
        profileCategory: 'Doctor',
      );
      await details.saveLocally('jane-123');

      final loaded = await UserProfileDetails.loadLocally('jane-123');
      expect(loaded, isNotNull);
      expect(loaded!.name, 'Jane Doe');
      expect(loaded.currentAddress, 'Gulshan 2, Dhaka');
      expect(loaded.profileCategory, 'Doctor');
    });
  });

  group('Facebook Style Profile UI Tests', () {
    testWidgets('EditProfileScreen renders all basic info and work & education sections', (tester) async {
      final details = UserProfileDetails(name: 'Your Name');
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => AppState(),
            child: EditProfileScreen(profile: details),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Screen title
      expect(find.text('Edit profile'), findsOneWidget);

      // Section titles
      expect(find.text('Basic info'), findsOneWidget);
      expect(find.text('Work and education'), findsOneWidget);

      // Basic info items
      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Gender'), findsOneWidget);
      expect(find.text('Birthday'), findsOneWidget);
      expect(find.text('Relationship status'), findsOneWidget);

      // Work & education items
      expect(find.text('Profile category'), findsOneWidget);
      expect(find.text('Work'), findsOneWidget);
      expect(find.text('Education'), findsOneWidget);
    });

    testWidgets('ContactBasicInfoScreen renders contact, addresses and social links option', (tester) async {
      final details = UserProfileDetails(name: 'Your Name');
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => AppState(),
            child: ContactBasicInfoScreen(profile: details),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Contact and basic info'), findsOneWidget);
      expect(find.text('Contact info'), findsOneWidget);
      expect(find.text('Phone'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Website'), findsOneWidget);

      expect(find.text('Location & address'), findsOneWidget);
      expect(find.text('Current address (Where you live)'), findsOneWidget);
      expect(find.text('Permanent address'), findsOneWidget);
      expect(find.text('Forum live (Where you stay)'), findsOneWidget);

      expect(find.text('Social links'), findsWidgets);
    });

    testWidgets('SocialLinksScreen renders 10 platforms and add button', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final details = UserProfileDetails(name: 'Your Name');
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => AppState(),
            child: SocialLinksScreen(profile: details),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Social links'), findsOneWidget);
      expect(find.text('Facebook'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('YouTube'), findsOneWidget);
      expect(find.text('TikTok'), findsOneWidget);
      expect(find.text('LinkedIn'), findsOneWidget);
      expect(find.text('X (Twitter)'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('Add social link'), findsOneWidget);
    });

    testWidgets('DetailedAboutScreen renders 5 tabs and overview content', (tester) async {
      final details = UserProfileDetails(name: 'Your Name');
      await tester.pumpWidget(
        MaterialApp(
          home: ChangeNotifierProvider(
            create: (_) => AppState(),
            child: DetailedAboutScreen(profile: details),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check all 5 tabs
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Work and education'), findsOneWidget);
      expect(find.text('Places lived'), findsOneWidget);
      expect(find.text('Contact and basic info'), findsOneWidget);
      expect(find.text('Social links'), findsOneWidget);

      // In overview tab
      expect(find.text('Personal information'), findsOneWidget);
      expect(find.text('Edit'), findsWidgets);
    });

    testWidgets('AboutMeBottomSheet renders Screen 8 gradient header, options & tagline', (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final details = UserProfileDetails(name: 'Your Name');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AboutMeBottomSheet(profile: details),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header
      expect(find.text('About Me'), findsOneWidget);
      expect(find.text('Know more about me'), findsOneWidget);

      // Options
      expect(find.text('Personal information'), findsOneWidget);
      expect(find.text('Profile Category'), findsOneWidget);
      expect(find.text('Work'), findsOneWidget);
      expect(find.text('Education'), findsOneWidget);
      expect(find.text('Places Lived'), findsOneWidget);
      expect(find.text('Contact Info'), findsOneWidget);
      expect(find.text('Social Links'), findsOneWidget);

      // Tagline
      expect(find.text("Let's do something amazing together!"), findsOneWidget);
    });
  });
}
