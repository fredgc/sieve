import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sieve/main.dart';
import 'package:sieve/l10n/l10n_extension.dart';
import 'package:sieve/models/audio_engine.dart';
import 'package:sieve/models/multiplayer_engine.dart';
import 'package:sieve/models/theme_controller.dart';
import 'package:sieve/models/tv_mode.dart';
import 'package:sieve/widgets/html_doc_viewer.dart';

void main() {
  testWidgets(
    'SieveApp smoke test starts at 0 - Ready... with harmonics off by default',
    (WidgetTester tester) async {
      await tester.pumpWidget(const SieveApp());
      expect(find.text('Sieve of Eratosthenes'), findsOneWidget);
      expect(find.text('0 - Ready...'), findsOneWidget);
      expect(find.text('NUMBER STREAM GRID'), findsOneWidget);
      expect(find.text('Score: 0'), findsOneWidget);
      expect(find.text('Guess Next (#1)'), findsOneWidget);
      expect(AudioEngine.instance.playHarmonics, isFalse);
    },
  );

  testWidgets(
    'Next-number prime guessing evaluates correctly on step forward',
    (WidgetTester tester) async {
      await tester.pumpWidget(const SieveApp());

      // Initially at 0, target is 1
      expect(find.text('Guess Next (#1)'), findsOneWidget);
      expect(find.text('Score: 0'), findsOneWidget);

      // Toggle guess for #1
      await tester.tap(find.text('Guess Next (#1)'));
      await tester.pump();
      expect(find.text('Guessed #1'), findsOneWidget);

      // Step forward to 1 (1 is not prime -> wrong guess: score drops to -1)
      await tester.tap(find.byTooltip('Step Forward'));
      await tester.pump();
      expect(find.text('Score: -1'), findsOneWidget);
      expect(find.text('-1'), findsOneWidget);

      // Target is now 2
      expect(find.text('Guess Next (#2)'), findsOneWidget);

      // Toggle guess for #2
      await tester.tap(find.text('Guess Next (#2)'));
      await tester.pump();
      expect(find.text('Guessed #2'), findsOneWidget);

      // Step forward to 2 (2 is prime -> correct guess: -1 + 1 = 0)
      await tester.tap(find.byTooltip('Step Forward'));
      await tester.pump();
      expect(find.text('Score: 0'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);

      // Let feedback timers finish
      await tester.pump(const Duration(seconds: 1));
    },
  );

  testWidgets('Keyboard shortcuts: P, Space, Left/Right arrow, Up/Down arrow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SieveApp());

    // 1. P = play/pause
    expect(find.byTooltip('Play (P)'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pump();
    expect(find.byTooltip('Pause (P)'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
    await tester.pump();
    expect(find.byTooltip('Play (P)'), findsOneWidget);

    // 2. Space = guess next
    expect(find.text('Guess Next (#1)'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text('Guessed #1'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(find.text('Guess Next (#1)'), findsOneWidget);

    // 3. Left / Right arrow = slows or increases tempo
    expect(find.byTooltip('Tempo: 1.0 Hz (60 BPM)'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(find.byTooltip('Tempo: 1.2 Hz (72 BPM)'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(find.byTooltip('Tempo: 1.0 Hz (60 BPM)'), findsOneWidget);

    // 4. Up / Down arrow = scrolls grid 1/2 box
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump(const Duration(milliseconds: 150));
  });

  testWidgets('Player stats dialog opens and displays records', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SieveApp());
    await tester.pumpAndSettle();

    // Tap the Leaderboard / Stats button
    final statsButton = find.byTooltip('Player Stats & Records');
    expect(statsButton, findsOneWidget);
    await tester.tap(statsButton);
    await tester.pumpAndSettle();

    expect(find.text('Player Stats & Records'), findsOneWidget);
    expect(find.text('HIGH SCORE'), findsOneWidget);
    expect(find.text('BEST STREAK'), findsOneWidget);
    expect(find.text('ALL-TIME ACCURACY'), findsOneWidget);

    // Close the dialog
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Player Stats & Records'), findsNothing);
  });

  testWidgets('Volume menu button opens popup with mute toggle and slider', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SieveApp());
    await tester.pumpAndSettle();

    // Volume menu button exists in header
    expect(find.byTooltip('Volume: 80%'), findsOneWidget);
    expect(AudioEngine.instance.isMuted, isFalse);

    // Tap volume button to open popup menu
    await tester.tap(find.byKey(const Key('volume_menu_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('volume_menu_mute_button')), findsOneWidget);
    expect(find.byKey(const Key('volume_menu_slider')), findsOneWidget);

    // Tap mute button inside popup
    await tester.tap(find.byKey(const Key('volume_menu_mute_button')));
    await tester.pumpAndSettle();
    expect(AudioEngine.instance.isMuted, isTrue);
    expect(find.byTooltip('Volume: 0%'), findsOneWidget);

    // Tap unmute inside popup
    await tester.tap(find.byKey(const Key('volume_menu_mute_button')));
    await tester.pumpAndSettle();
    expect(AudioEngine.instance.isMuted, isFalse);
    expect(find.byTooltip('Volume: 80%'), findsOneWidget);
  });

  testWidgets(
    'About dialog displays Privacy Policy button and opens Privacy Policy modal',
    (WidgetTester tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'sieve',
        packageName: 'com.example.sieve',
        version: '3.0.5',
        buildNumber: '1',
        buildSignature: '',
      );
      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Open About dialog
      await tester.tap(find.byTooltip('About & Help'));
      await tester.pumpAndSettle();
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Harmonic Analogy'), findsOneWidget);
      expect(find.byType(SelectionArea), findsAtLeast(1));
      expect(find.textContaining('About Sieve of Eratosthenes (v'), findsNothing);

      // Tap Harmonic Analogy button (opens Audio-Visual Analogy dialog)
      final harmonicsButton = find.text('Harmonic Analogy');
      await tester.ensureVisible(harmonicsButton);
      await tester.pumpAndSettle();
      await tester.tap(harmonicsButton);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('1. Primes as Atomic Tones'),
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('2. Composites as Harmonic Chords'),
        ),
        findsOneWidget,
      );

      // Close Analogy modal
      await tester.tap(find.text('Close').last);
      await tester.pumpAndSettle();

      // Tap Privacy Policy button
      final privacyButton = find.text('Privacy Policy');
      await tester.ensureVisible(privacyButton);
      await tester.pumpAndSettle();
      await tester.tap(privacyButton);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('Zero-PII & Privacy by Design'),
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('Children & Classroom Safe'),
        ),
        findsOneWidget,
      );

      // Close Privacy Policy modal
      await tester.tap(find.text('Close').last);
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is RichText &&
              w.text.toPlainText().contains('Zero-PII & Privacy by Design'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets('How to Play dialog loads markdown rules and dismisses', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SieveApp());
    await tester.pumpAndSettle();

    // Open How to Play dialog
    await tester.tap(find.byTooltip('How to Play (Game Rules)'));
    await tester.pumpAndSettle();
    expect(find.text('How to Play'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains('Objective'),
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is RichText &&
            w.text.toPlainText().contains('How to Predict the Next Prime'),
      ),
      findsOneWidget,
    );

    // Dismiss with Got it! Let's Play button
    await tester.tap(find.text("Got it! Let's Play"));
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains('Objective'),
      ),
      findsNothing,
    );
  });

  testWidgets(
    'Multiplayer dialog opens and allows switching between Join and Host tabs',
    (WidgetTester tester) async {
      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Open Multiplayer dialog
      await tester.tap(find.byTooltip('Multiplayer Match'));
      await tester.pumpAndSettle();
      expect(find.text('Multiplayer Challenge'), findsOneWidget);
      expect(find.text('Join Room'), findsOneWidget);
      expect(find.text('Host Room'), findsOneWidget);

      // Switch to Host tab
      await tester.tap(find.text('Host Room'));
      await tester.pumpAndSettle();
      expect(find.text('Create New Room'), findsOneWidget);

      // Dismiss dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Multiplayer Challenge'), findsNothing);
    },
  );

  testWidgets(
    'Guest in multiplayer room sees Leave Room button and disabled transport controls',
    (WidgetTester tester) async {
      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Verify solo transport controls exist
      expect(find.byIcon(Icons.replay), findsOneWidget);
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
      expect(find.byIcon(Icons.skip_next), findsOneWidget);
      expect(find.text('Leave Room'), findsNothing);

      // Simulate joining room as guest with waiting status
      MultiplayerEngine.instance.setTestState(
        roomCode: '7K3W',
        playerId: 'guest_1',
        isHost: false,
        roomState: const RoomState(
          code: '7K3W',
          status: 'waiting',
          hostId: 'host_1',
          tempoHz: 1.0,
          startServerTime: 0,
          createdAt: 0,
          lastActivity: 0,
          players: {},
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Now transport buttons are replaced with Leave Room button & host controls badge
      expect(find.text('Leave Room'), findsAtLeast(1));
      expect(find.text('Host Controls (Room 7K3W)'), findsOneWidget);
      expect(find.byIcon(Icons.replay), findsNothing);
      expect(find.byIcon(Icons.skip_next), findsNothing);
      expect(find.text('7K3W'), findsOneWidget); // Leaderboard room code header

      // Clean up / quit game and leave room back to solo mode
      MultiplayerEngine.instance.setTestState(
        roomCode: null,
        playerId: null,
        isHost: false,
        roomState: null,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byIcon(Icons.replay), findsOneWidget);
      // Leaderboard should no longer be displayed
      expect(find.text('7K3W'), findsNothing);
      expect(find.text('Leave Room'), findsNothing);
    },
  );

  testWidgets('SieveApp renders in Spanish locale', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SieveHomeScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Criba de Eratóstenes'), findsOneWidget);
    expect(find.text('0 - Listo...'), findsOneWidget);
    expect(find.text('CUADRÍCULA DE NÚMEROS'), findsOneWidget);
    expect(find.text('Puntos: 0'), findsOneWidget);
    expect(find.text('Adivinar Siguiente (#1)'), findsOneWidget);
    expect(find.text('Armónicos'), findsOneWidget);
  });

  testWidgets('Language dropdown menu toggles application locale', (
    WidgetTester tester,
  ) async {
    LocaleController.currentLocale.value = null;

    await tester.pumpWidget(const SieveApp());
    await tester.pumpAndSettle();

    // Initially in English
    expect(find.text('NUMBER STREAM GRID'), findsOneWidget);

    // Tap language switcher button
    final languageButton = find.byTooltip('Switch Language');
    expect(languageButton, findsOneWidget);
    await tester.tap(languageButton);
    await tester.pumpAndSettle();

    // Dropdown contains options
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Español'), findsOneWidget);

    // Select Español
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();

    // Now app is in Spanish
    expect(find.text('CUADRÍCULA DE NÚMEROS'), findsOneWidget);
    expect(find.text('NUMBER STREAM GRID'), findsNothing);

    // Clean up
    LocaleController.currentLocale.value = null;
  });

  testWidgets(
    'About dialog loads Spanish documentation when locale is Spanish',
    (WidgetTester tester) async {
      PackageInfo.setMockInitialValues(
        appName: 'sieve',
        packageName: 'com.example.sieve',
        version: '3.0.5',
        buildNumber: '1',
        buildSignature: '',
      );
      await tester.pumpWidget(
        const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SieveHomeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Open About dialog
      await tester.tap(find.byTooltip('Acerca de y Ayuda'));
      await tester.pumpAndSettle();

      // Tap Privacy Policy button
      final privacyButton = find.text('Política de Privacidad');
      await tester.ensureVisible(privacyButton);
      await tester.pumpAndSettle();
      await tester.tap(privacyButton);
      await tester.pumpAndSettle();

      // Verify Spanish Privacy text is loaded
      expect(
        find.byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains('Zero-PII'),
        ),
        findsAtLeast(1),
      );
    },
  );

  test('All supported locales have valid translations in sieve', () {
    for (final locale in LocaleController.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      expect(l10n.appTitle.isNotEmpty, isTrue);
      expect(l10n.switchLanguageTooltip.isNotEmpty, isTrue);
      expect(l10n.primeNumberBadge.isNotEmpty, isTrue);
    }
  });

  test('All localized ARB files maintain key parity with app_en.arb', () {
    final enContent = File('lib/l10n/app_en.arb').readAsStringSync();
    final enJson = jsonDecode(enContent) as Map<String, dynamic>;
    final enKeys = enJson.keys.where((k) => !k.startsWith('@')).toSet();

    final targetArbFiles = [
      'app_de.arb',
      'app_es.arb',
      'app_fr.arb',
      'app_ja.arb',
      'app_lt.arb',
      'app_pt.arb',
      'app_zh.arb',
    ];

    for (final file in targetArbFiles) {
      final content = File('lib/l10n/$file').readAsStringSync();
      final json = jsonDecode(content) as Map<String, dynamic>;
      for (final key in enKeys) {
        expect(
          json.containsKey(key),
          isTrue,
          reason: 'ARB file $file is missing key "$key"',
        );
      }
    }
  });

  testWidgets(
    'Theme toggle button switches between dark and light modes',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await ThemeController.initialize();
      expect(ThemeController.themeMode.value, ThemeMode.dark);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      final themeButton = find.byWidgetPredicate(
        (w) =>
            w is IconButton &&
            (w.tooltip == 'Switch to Light Mode' ||
                w.tooltip == 'Switch to Dark Mode'),
      );
      expect(themeButton, findsOneWidget);

      await tester.tap(themeButton);
      await tester.pumpAndSettle();

      expect(ThemeController.themeMode.value, ThemeMode.light);

      await tester.tap(themeButton);
      await tester.pumpAndSettle();

      expect(ThemeController.themeMode.value, ThemeMode.dark);
    },
  );

  testWidgets(
    'Narrow display splits header into two rows and truncates title to Sieve',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Header is split into two rows in narrow mode
      expect(find.byKey(const Key('narrow_header_bar')), findsOneWidget);

      // Title is truncated to short form when full title does not fit
      expect(find.text('Sieve'), findsOneWidget);
      expect(find.text('Sieve of Eratosthenes'), findsNothing);

      // Audio and multiplayer controls remain accessible in the second row
      expect(
        find.descendant(
          of: find.byKey(const Key('narrow_header_bar')),
          matching: find.text('Harmonics'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('narrow_header_bar')),
          matching: find.byTooltip('Volume: 80%'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('narrow_header_bar')),
          matching: find.byTooltip('Multiplayer Match'),
        ),
        findsOneWidget,
      );
      // Theme toggle and language switcher move to the second row in narrow mode
      expect(
        find.descendant(
          of: find.byKey(const Key('narrow_header_bar')),
          matching: find.byTooltip('Switch Language'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('narrow_header_bar')),
          matching: find.byWidgetPredicate(
            (w) =>
                w is IconButton &&
                (w.tooltip == 'Switch to Light Mode' ||
                    w.tooltip == 'Switch to Dark Mode'),
          ),
        ),
        findsOneWidget,
      );
      // About & Help stays in the top AppBar
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byTooltip('About & Help'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Narrow display shrinks title font size to fit full title before truncating',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(450, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('narrow_header_bar')), findsOneWidget);
      final titleFinder = find.text('Sieve of Eratosthenes');
      expect(titleFinder, findsOneWidget);
      expect(find.text('Sieve'), findsNothing);

      final titleWidget = tester.widget<Text>(titleFinder);
      expect(titleWidget.style?.fontSize, lessThan(18.0));
    },
  );

  testWidgets(
    'Wide display keeps single-row header and shows full title when it fits',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('narrow_header_bar')), findsNothing);
      expect(find.text('Sieve of Eratosthenes'), findsOneWidget);
      expect(find.text('Sieve'), findsNothing);
    },
  );

  testWidgets(
    'Medium narrow display splits header into two rows while keeping full title',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(650, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Header splits into two rows so the full title still fits on row 1
      expect(find.byKey(const Key('narrow_header_bar')), findsOneWidget);
      expect(find.text('Sieve of Eratosthenes'), findsOneWidget);
      expect(find.text('Sieve'), findsNothing);
    },
  );

  testWidgets(
    'Multiplayer lobby dialog renders QR and invite link on non-HTTP Uri.base',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      MultiplayerEngine.instance.setTestState(
        roomCode: 'ABCD',
        playerId: 'host_1',
        isHost: true,
        roomState: const RoomState(
          code: 'ABCD',
          status: 'waiting',
          hostId: 'host_1',
          tempoHz: 1.0,
          startServerTime: 0,
          createdAt: 0,
          lastActivity: 0,
          players: {
            'host_1': RoomPlayer(
              id: 'host_1',
              name: 'Host',
              sessionToken: 'tok',
              isHost: true,
            ),
          },
        ),
      );
      addTearDown(() {
        MultiplayerEngine.instance.setTestState(
          roomCode: null,
          playerId: null,
          isHost: false,
          roomState: null,
        );
      });

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Multiplayer Match'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Lobby: Room ABCD'), findsOneWidget);
      expect(find.text('Copy Link'), findsOneWidget);
      expect(find.text('Start Match'), findsOneWidget);
    },
  );

  testWidgets(
    'Android TV mode applies 5% overscan padding and fits 1080p TV viewport',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));
      PackageInfo.setMockInitialValues(
        appName: 'sieve',
        packageName: 'com.example.sieve',
        version: '3.2.0',
        buildNumber: '6',
        buildSignature: '',
      );

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final paddingFinder = find.byKey(const Key('tv_overscan_padding'));
      expect(paddingFinder, findsOneWidget);
      final padding = tester.widget<Padding>(paddingFinder);
      expect(
        padding.padding,
        const EdgeInsets.symmetric(horizontal: 48.0, vertical: 27.0),
      );

      // Play button is autofocused on TV launch
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'play_pause_button',
      );
    },
  );

  testWidgets(
    'Android TV D-pad arrows navigate when paused and Play focuses Guess Next',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));
      PackageInfo.setMockInitialValues(
        appName: 'sieve',
        packageName: 'com.example.sieve',
        version: '3.2.0',
        buildNumber: '6',
        buildSignature: '',
      );

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // While paused, arrowRight moves focus instead of changing tempo
      expect(find.byTooltip('Tempo: 1.0 Hz (60 BPM)'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tempo: 1.0 Hz (60 BPM)'), findsOneWidget);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        isNot('play_pause_button'),
      );

      // Starting playback focuses the Guess Next button
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
      await tester.pump();
      await tester.pump();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'guess_next_button',
      );

      // Pressing Select triggers Guess Next immediately
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
      expect(find.text('Guessed #1'), findsOneWidget);

      // Pause cleanly before teardown
      await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlayPause);
      await tester.pump();
    },
  );

  testWidgets(
    'Android TV compact mode puts tempo in popup menu that dismisses on Select',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));
      PackageInfo.setMockInitialValues(
        appName: 'sieve',
        packageName: 'com.example.sieve',
        version: '3.2.0',
        buildNumber: '6',
        buildSignature: '',
      );

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Compact mode hides inline tempo slider and shows tempo menu button
      // to the left of Restart
      expect(find.byKey(const Key('tempo_slider')), findsNothing);
      expect(find.byKey(const Key('tempo_menu_button')), findsOneWidget);
      final tempoX = tester.getCenter(find.byKey(const Key('tempo_menu_button'))).dx;
      final restartX = tester.getCenter(find.byIcon(Icons.replay)).dx;
      expect(tempoX, lessThan(restartX));

      // Open Tempo popup via tap/select
      await tester.tap(find.byKey(const Key('tempo_menu_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tempo_popup_slider')), findsOneWidget);
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'tempo_popup_slider',
      );

      // Right arrow adjusts tempo from 1.0 Hz to 1.2 Hz
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.textContaining('1.2 Hz'), findsAtLeast(1));

      // Select dismisses the tempo popup
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tempo_popup_slider')), findsNothing);
      expect(find.byTooltip('Tempo: 1.2 Hz (72 BPM)'), findsOneWidget);
    },
  );

  testWidgets(
    'Android TV D-pad navigates right from Volume button to Multiplayer button',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Focus the Volume button and press Right arrow
      final volumeIcon = tester.element(
        find.descendant(
          of: find.byKey(const Key('volume_menu_button')),
          matching: find.byType(Icon),
        ),
      );
      Focus.of(volumeIcon).requestFocus();
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();

      // Pressing Select should open the Multiplayer dialog (next button right)
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.text('Multiplayer Challenge'), findsOneWidget);
    },
  );

  testWidgets(
    'Tall non-TV display shows inline tempo slider when 4+ grid rows fit',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tempo_slider')), findsOneWidget);
      expect(find.byKey(const Key('tempo_menu_button')), findsNothing);
    },
  );

  testWidgets(
    'Android TV top-row down arrow navigates directly to Play/Pause button',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));
      PackageInfo.setMockInitialValues(
        appName: 'sieve',
        packageName: 'com.example.sieve',
        version: '3.2.0',
        buildNumber: '6',
        buildSignature: '',
      );

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Focus a top-row button (Volume)
      final volumeIcon = tester.element(
        find.descendant(
          of: find.byKey(const Key('volume_menu_button')),
          matching: find.byType(Icon),
        ),
      );
      Focus.of(volumeIcon).requestFocus();
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        isNot('play_pause_button'),
      );

      // Press Down from the top row -> jumps directly to Play/Pause
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'play_pause_button',
      );
    },
  );

  testWidgets(
    'Android TV help dialog scrolls with D-pad, switches pages, and prints plain URLs',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));
      PackageInfo.setMockInitialValues(
        appName: 'sieve',
        packageName: 'com.example.sieve',
        version: '3.2.0',
        buildNumber: '6',
        buildSignature: '',
      );

      // Verify plain-URL formatting strips anchor tags and prints URLs
      final formatted = HtmlDocViewer.formatHtmlForTv(
        '<p>Read <a href="https://en.wikipedia.org/wiki/Sieve">Wikipedia</a> '
        'or <a href="https://www.gchouse.org">www.gchouse.org</a> or '
        '<a href="analogy.html">Audio-Visual Analogy</a>.</p>',
      );
      expect(formatted, isNot(contains('<a ')));
      expect(
        formatted,
        contains('Wikipedia (https://en.wikipedia.org/wiki/Sieve)'),
      );
      expect(formatted, contains('https://www.gchouse.org'));
      expect(formatted, contains('Audio-Visual Analogy'));

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Clear rootBundle cache so assets loaded in earlier FakeAsync zones
      // resolve cleanly in this test's zone.
      rootBundle.clear();
      addTearDown(rootBundle.clear);

      // Open About & Help dialog
      await tester.tap(find.byTooltip('About & Help'));
      await tester.pumpAndSettle();

      // Scroll area is autofocused on TV
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'help_doc_scroll');

      // Right arrow jumps to the dialog action buttons so another page can be selected
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        isNot('help_doc_scroll'),
      );

      // Activate focused page button (Harmonic Analogy)
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.text('Audio-Visual Analogy'), findsOneWidget);
    },
  );

  testWidgets(
    'Compact hero bar is single-row on TV and Stats dialog autofocuses Close',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Single-row compact hero bar is used on TV
      expect(find.byKey(const Key('compact_hero_row')), findsOneWidget);

      // Open Stats dialog -> Close button is autofocused
      await tester.tap(find.byTooltip('Player Stats & Records'));
      await tester.pumpAndSettle();
      expect(find.text('Player Stats & Records'), findsOneWidget);
      final closeBtn = tester.element(
        find.descendant(
          of: find.byKey(const Key('stats_close_button')),
          matching: find.text('Close'),
        ),
      );
      expect(Focus.of(closeBtn).hasFocus, isTrue);

      // Select dismisses Stats dialog immediately
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pumpAndSettle();
      expect(find.text('Player Stats & Records'), findsNothing);
    },
  );

  testWidgets(
    'Multiplayer Host name defaults to device name, persists, and navigates to Create Room',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      TvMode.setDebugOverride(true);
      TvMode.setDeviceNameOverride('Living Room TV');
      addTearDown(() {
        TvMode.setDebugOverride(null);
        TvMode.setDeviceNameOverride(null);
      });

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      // Open Multiplayer dialog and switch to Host Room tab
      await tester.tap(find.byTooltip('Multiplayer Match'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Host Room'));
      await tester.pumpAndSettle();

      // Host screen name is pre-filled with device name
      final hostField = tester.widget<TextField>(
        find.byKey(const Key('host_name_field')),
      );
      expect(hostField.controller?.text, 'Living Room TV');

      // Submitting host name moves focus to Create New Room button
      await tester.enterText(
        find.byKey(const Key('host_name_field')),
        'Family TV',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'create_room_btn',
      );

      // D-pad Down from host name field also moves focus to Create New Room
      hostField.focusNode?.requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'create_room_btn',
      );

      // Persisted host name is restored on next dialog open
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('multiplayer_host_name'), 'Family TV');
    },
  );

  testWidgets(
    'Android TV rightmost buttons navigate Right to grid scrollbar and Left back to Play/Pause',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));

      tester.view.physicalSize = const Size(960, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('tv_grid_scrollbar')), findsOneWidget);

      // Focus bottom-right Game Rules button and press Right -> focuses grid scrollbar
      final helpIcon = tester.element(
        find.descendant(
          of: find.byKey(const Key('game_rules_help_button')),
          matching: find.byType(Icon),
        ),
      );
      Focus.of(helpIcon).requestFocus();
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'grid_scrollbar');

      // Down/Up arrows scroll without leaving the grid scrollbar
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'grid_scrollbar');

      // Left arrow from grid scrollbar jumps directly to Play/Pause
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'play_pause_button',
      );

      // Focus top-right Language button and press Right -> also focuses grid scrollbar
      final langIcon = tester.element(
        find.descendant(
          of: find.byKey(const Key('language_menu_button')),
          matching: find.byType(Icon),
        ),
      );
      Focus.of(langIcon).requestFocus();
      await tester.pumpAndSettle();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'grid_scrollbar');
    },
  );

  testWidgets(
    'Android TV exhaustive D-pad traversal reaches every top-bar and bottom-bar control',
    (WidgetTester tester) async {
      TvMode.setDebugOverride(true);
      addTearDown(() => TvMode.setDebugOverride(null));

      tester.view.physicalSize = const Size(1200, 675);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const SieveApp());
      await tester.pumpAndSettle();

      bool isFocused(Finder finder) {
        final node = Focus.of(tester.element(finder));
        return node.hasFocus;
      }

      // 1. Start on Play/Pause
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'play_pause_button',
      );

      // Walk LEFT across Restart -> Tempo
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(
        isFocused(find.byIcon(Icons.replay)),
        isTrue,
        reason: 'Left from Play should focus Restart',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(
        isFocused(
          find.descendant(
            of: find.byKey(const Key('tempo_menu_button')),
            matching: find.byType(Icon),
          ),
        ),
        isTrue,
        reason: 'Left from Restart should focus Tempo',
      );

      // Walk RIGHT across Restart -> Play -> Step -> Guess Next -> Stats -> Game Rules -> Grid Scrollbar
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(isFocused(find.byIcon(Icons.replay)), isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'play_pause_button',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        isFocused(find.byIcon(Icons.skip_next)),
        isTrue,
        reason: 'Right from Play should focus Step',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'guess_next_button',
        reason: 'Right from Step should focus Guess Next',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        isFocused(find.byIcon(Icons.leaderboard_rounded)),
        isTrue,
        reason: 'Right from Guess Next should focus Stats',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        isFocused(
          find.descendant(
            of: find.byKey(const Key('game_rules_help_button')),
            matching: find.byType(Icon),
          ),
        ),
        isTrue,
        reason: 'Right from Stats should focus Game Rules',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'grid_scrollbar',
        reason: 'Right from Game Rules should focus Grid Scrollbar',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'play_pause_button',
        reason: 'Left from Grid Scrollbar should focus Play/Pause',
      );

      // 2. Walk across entire Top Row: Harmonics -> Volume -> Multiplayer -> Theme -> About -> Language -> Grid Scrollbar
      final harmonicsText = tester.element(
        find.descendant(
          of: find.byKey(const Key('harmonics_toggle_button')),
          matching: find.text('Harmonics'),
        ),
      );
      Focus.of(harmonicsText).requestFocus();
      await tester.pumpAndSettle();
      expect(Focus.of(harmonicsText).hasFocus, isTrue);

      // Single Right press from Harmonics should land directly on Volume (no double focus stop on Checkbox!)
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        isFocused(
          find.descendant(
            of: find.byKey(const Key('volume_menu_button')),
            matching: find.byType(Icon),
          ),
        ),
        isTrue,
        reason: 'Right from Harmonics should land directly on Volume',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        isFocused(find.byIcon(Icons.groups_rounded)),
        isTrue,
        reason: 'Right from Volume should focus Multiplayer',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        isFocused(find.byIcon(Icons.light_mode_outlined)) ||
            isFocused(find.byIcon(Icons.dark_mode_outlined)),
        isTrue,
        reason: 'Right from Multiplayer should focus Theme toggle',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        isFocused(
          find.descendant(
            of: find.byType(AppBar),
            matching: find.byIcon(Icons.help_outline),
          ),
        ),
        isTrue,
        reason: 'Right from Theme should focus About & Help',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        isFocused(
          find.descendant(
            of: find.byKey(const Key('language_menu_button')),
            matching: find.byType(Icon),
          ),
        ),
        isTrue,
        reason: 'Right from About & Help should focus Language',
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'grid_scrollbar',
        reason: 'Right from Language should focus Grid Scrollbar',
      );
    },
  );
}
