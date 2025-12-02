add .
import 'package:flutter/material.dart';
import 'home.page.dart'; // import the home page

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CNN TFLite Demo',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: const HomePage(), // set HomePage as the first screen
    );
  }
}
