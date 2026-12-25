import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app/app.dart';

/// Application entry point.
/// All previous boilerplate, stateful counter code, and demo UI have been removed.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set translucent status bar for immersive full-screen gradient
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ),
  );

  // Lock to portrait orientation for standard mobile experience
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const StayLoApp());
}
