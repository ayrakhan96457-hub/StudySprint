import 'package:flutter/material.dart';
import 'screen/welcome_page.dart';

void main() {
  runApp(const StudySprintApp());
}

class StudySprintApp extends StatelessWidget {
  const StudySprintApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const WelcomePage(),
    );
  }
}