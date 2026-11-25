import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/api_key_store.dart';
import 'services/vision_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ImageDescriberApp());
}

class ImageDescriberApp extends StatelessWidget {
  const ImageDescriberApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Opisz zdjęcie',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: HomeScreen(
        apiKeyStore: ApiKeyStore(),
        visionService: VisionService(),
      ),
    );
  }
}
