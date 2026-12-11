import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BD Super AI',
      theme: ThemeData(primarySwatch: Colors.purple),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final LocalAuthentication auth = LocalAuthentication();
  final SpeechToText stt = SpeechToText();
  final FlutterTts tts = FlutterTts();
  String text = "BD Super AI Ready";
  bool isListening = false;

  Future<void> authenticate() async {
    try {
      bool canCheck = await auth.canCheckBiometrics;
      if (!canCheck) {
        setState(() => text = "No Fingerprint Sensor");
        return;
      }
      bool didAuth = await auth.authenticate(
        localizedReason: 'Unlock BD Super AI',
        options: const AuthenticationOptions(biometricOnly: false),
      );
      if (didAuth) {
        setState(() => text = "Unlocked! Speak now...");
        listen();
      }
    } catch (e) {
      setState(() => text = "Auth Error: $e");
    }
  }

  Future<void> listen() async {
    bool available = await stt.initialize();
    if (available) {
      setState(() => isListening = true);
      stt.listen(onResult: (result) {
        setState(() => text = result.recognizedWords);
      });
    }
  }

  Future<void> speak() async {
    await tts.setLanguage("bn-BD");
    await tts.speak(text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("BD Super AI")),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.fingerprint, size: 100, color: Colors.purple),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(text, style: const TextStyle(fontSize: 20), textAlign: TextAlign.center),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: authenticate,
              icon: const Icon(Icons.fingerprint),
              label: const Text("Unlock & Speak"),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: speak,
              icon: const Icon(Icons.volume_up),
              label: const Text("Play Voice"),
            ),
          ],
        ),
      ),
    );
  }
}
