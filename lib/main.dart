import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const AuthScreen(),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final LocalAuthentication auth = LocalAuthentication();
  Future<void> _auth() async {
    try {
      bool ok = await auth.authenticate(localizedReason: 'BD Super AI খুলতে PIN / Fingerprint দিন', options: const AuthenticationOptions(biometricOnly: false));
      if (ok && mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ChatScreen()));
    } catch (e) {
      if(mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const ChatScreen()));
    }
  }
  @override
  void initState(){ super.initState(); _auth(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.fingerprint, size:80, color: Colors.cyan), const SizedBox(height:20), const Text('BD Super AI', style: TextStyle(fontSize:28, fontWeight: FontWeight.bold)), const SizedBox(height:20), ElevatedButton(onPressed: _auth, child: const Text('Unlock with PIN / Fingerprint'))])));
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final _storage = const FlutterSecureStorage();
  final _keyController = TextEditingController();
  String _lastWords = "";
  String _aiResponse = "হ্যালো বস, বলেন কি করতে পারি?";
  bool _isListening = false;
  String? _apiKey;

  @override
  void initState(){ super.initState(); _loadKey(); _init(); _tts.setLanguage("bn-BD"); }
  Future<void> _loadKey() async { _apiKey = await _storage.read(key: 'gemini_key'); setState((){}); }
  Future<void> _init() async { await _speech.initialize(); }
  void _start() async { setState(()=>_isListening=true); await _speech.listen(localeId: "bn-BD", onResult: (r){ setState(()=>_lastWords=r.recognizedWords); }); }
  void _stop() async {
    await _speech.stop(); setState(()=>_isListening=false);
    if(_lastWords.isEmpty) return;
    if(_apiKey==null||_apiKey!.isEmpty){ setState(()=>_aiResponse="প্রথমে Settings এ গিয়ে Gemini API Key দিন"); return; }
    setState(()=>_aiResponse="ভাবছি...");
    try{
      final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: _apiKey!);
      final res = await model.generateContent([Content.text("তুমি BD Super AI, বাংলায় সংক্ষেপে উত্তর দাও: $_lastWords")]);
      setState(()=>_aiResponse=res.text??"বুঝতে পারিনি");
      await _tts.speak(_aiResponse);
      Future.delayed(const Duration(seconds:1), _start);
    }catch(e){ setState(()=>_aiResponse="Error: $e"); }
  }
  void _settings(){
    showDialog(context: context, builder: (_)=>AlertDialog(title: const Text("Gemini API Key"), content: TextField(controller: _keyController, decoration: const InputDecoration(hintText:"aistudio.google.com থেকে নিন")), actions: [TextButton(onPressed: () async { await _storage.write(key:'gemini_key', value:_keyController.text.trim()); _apiKey=_keyController.text.trim(); if(mounted) Navigator.pop(context); setState((){}); }, child: const Text("Save"))]));
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("BD Super AI"), actions: [IconButton(onPressed: _settings, icon: const Icon(Icons.settings))]),
      body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [Expanded(child: Center(child: Text(_aiResponse, style: const TextStyle(fontSize:22), textAlign: TextAlign.center))), Text("আপনি বললেন: $_lastWords", style: const TextStyle(color: Colors.grey)), const SizedBox(height:20), GestureDetector(onTapDown: (_)=>_start(), onTapUp: (_)=>_stop(), child: Container(height:80, width:80, decoration: BoxDecoration(color: _isListening?Colors.red:Colors.cyan, shape: BoxShape.circle), child: Icon(_isListening?Icons.mic:Icons.mic_none, size:40))), const SizedBox(height:10), Text(_isListening?"শুনছি...":"চেপে ধরে বলুন")]))
    );
  }
}
