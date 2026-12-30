import 'package:material_ui/material_ui.dart';

import 'detect_page.dart';
import 'file_page.dart';
import 'live_page.dart';
import 'speech_model.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF0B6E5F),
        brightness: brightness,
      ),
    );
    return MaterialApp(
      title: 'Shono',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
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
  final _model = SpeechModel();
  var _tab = 0;

  @override
  void initState() {
    super.initState();
    _model.load('en');
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shono'),
        actions: [LanguageButton(_model), const SizedBox(width: 8)],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LoadingBar(_model),
        ),
      ),
      body: SafeArea(
        child: switch (_tab) {
          0 => LivePage(_model),
          1 => FilePage(_model),
          _ => DetectPage(_model),
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (tab) => setState(() => _tab = tab),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.mic_none), label: 'Live'),
          NavigationDestination(icon: Icon(Icons.audio_file), label: 'File'),
          NavigationDestination(icon: Icon(Icons.translate), label: 'Detect'),
        ],
      ),
    );
  }
}
