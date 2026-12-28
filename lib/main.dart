import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_title.dart';
import 'output/ambience.dart';
import 'output/output_switchboard.dart';
import 'palette.dart';
import 'scene/scene_art.dart';
import 'station/station_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final switchboard = OutputSwitchboard.forThisPlatform();
  Ambience(switchboard).start();
  runApp(MorseApp(art: await SceneArt.load(), switchboard: switchboard));
}

class MorseApp extends StatelessWidget {
  const MorseApp({super.key, required this.art, required this.switchboard});

  final SceneArt art;
  final OutputSwitchboard switchboard;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appTitle,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: appFontFamily,
        scaffoldBackgroundColor: skyTop,
        colorScheme: const ColorScheme.dark(
          primary: lampLight,
          surface: skyTop,
          onSurface: textWhite,
        ),
      ),
      home: StationScreen(art: art, switchboard: switchboard),
    );
  }
}
