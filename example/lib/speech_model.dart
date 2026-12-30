import 'package:material_ui/material_ui.dart';
import 'package:shono/shono.dart';

/// The loaded language, shared by the pages.
class SpeechModel extends ChangeNotifier {
  Language language = languages.first;

  /// Null while loading.
  Shono? shono;
  double progress = 0;
  Object? error;

  /// Goes up with every load, and on dispose, so older loads know to give up.
  var _generation = 0;

  Future<void> load(String code) async {
    final generation = ++_generation;
    language = languageOf(code);
    final previous = shono;
    shono = null;
    error = null;
    progress = 0;
    notifyListeners();
    await previous?.dispose();

    Shono? loaded;
    try {
      loaded = await Shono.load(
        code,
        onProgress: (value) {
          if (generation != _generation) return;
          progress = value;
          notifyListeners();
        },
      );
    } catch (e) {
      if (generation == _generation) error = e;
    }
    // Another language may have been picked in the meantime.
    if (generation != _generation) return loaded?.dispose();
    shono = loaded;
    notifyListeners();
  }

  @override
  void dispose() {
    _generation++;
    shono?.dispose();
    super.dispose();
  }
}

/// Shows the language, and lets the user search for another one.
class LanguageButton extends StatelessWidget {
  const LanguageButton(this.model, {super.key});

  final SpeechModel model;

  @override
  Widget build(BuildContext context) {
    return SearchAnchor(
      viewHintText: 'Search ${languages.length} languages and variants',
      builder: (context, search) => ListenableBuilder(
        listenable: model,
        builder: (context, _) => TextButton.icon(
          onPressed: search.openView,
          icon: const Icon(Icons.arrow_drop_down),
          iconAlignment: IconAlignment.end,
          label: Text(model.language.name),
        ),
      ),
      suggestionsBuilder: (context, search) {
        final query = search.text.toLowerCase();
        return [
          for (final language in languages)
            if (language.name.toLowerCase().contains(query))
              ListTile(
                title: Text(language.name),
                trailing: Text(language.code),
                onTap: () {
                  search.closeView('');
                  search.clear();
                  model.load(language.code);
                },
              ),
        ];
      },
    );
  }
}

/// Download and loading progress, or what went wrong.
class LoadingBar extends StatelessWidget {
  const LoadingBar(this.model, {super.key});

  final SpeechModel model;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        if (model.shono != null) return const SizedBox(height: 4);
        if (model.error != null) {
          return LinearProgressIndicator(
            value: 1,
            color: Theme.of(context).colorScheme.error,
          );
        }
        final downloading = model.progress > 0 && model.progress < 1;
        return LinearProgressIndicator(
          value: downloading ? model.progress : null,
        );
      },
    );
  }
}
