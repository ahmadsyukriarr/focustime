import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/firebase_repositories.dart';
import 'data/notifier.dart';
import 'firebase_options.dart';
import 'state/app_data.dart';
import 'state/flight_timer.dart';
import 'state/settings.dart';

/// The app starts here: connect to Firebase, prepare the alerts, load what is
/// saved on the phone, then show the first screen.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Firebase.initializeApp(options: firebaseOptions);
  // Keep a copy of the data on the phone, so the app also works offline.
  firestore.FirebaseFirestore.instance.settings = const firestore.Settings(
    persistenceEnabled: true,
  );

  final prefs = await SharedPreferences.getInstance();
  final notifier = LocalNotifier();
  await notifier.init();
  final settings = Settings(prefs);
  final timer = FlightTimer(prefs, settings, notifier);
  final data = AppData(
    auth: FirebaseAuthRepository(),
    data: FirebaseDataRepository(),
    roomRepo: FirebaseRoomRepository(),
    settings: settings,
    timer: timer,
    notifier: notifier,
  );
  runApp(FocusTimeApp(settings: settings, timer: timer, data: data));
}
