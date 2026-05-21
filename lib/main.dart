import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';
import 'package:http/http.dart' as http;

void main() => runApp(MaterialApp(
  title: 'English Dictionary',
  debugShowCheckedModeBanner: false,
  theme: ThemeData(
    primarySwatch: Colors.indigo,
    // Using local system fonts to ensure 100% offline compatibility
    fontFamily: 'sans-serif',
  ),
  home: const DictionaryApp(),
));

class DictionaryApp extends StatefulWidget {
  const DictionaryApp({super.key});

  @override
  State<DictionaryApp> createState() => _DictionaryAppState();
}

class _DictionaryAppState extends State<DictionaryApp> {
  final TextEditingController _controller = TextEditingController();
  Map<String, dynamic>? _data;
  bool _isLoading = false;
  List<String> _history = [];

  Future<void> _lookupWord(String word) async {
    if (word.isEmpty) return;
    setState(() => _isLoading = true);

    try {
      // PLAN A: Try the Internet
      final response = await http.get(Uri.parse('https://api.dictionaryapi.dev/api/v2/entries/en/$word'));

      if (response.statusCode == 200) {
        setState(() {
          _data = json.decode(response.body)[0];
          if (!_history.contains(word)) _history.insert(0, word);
          _isLoading = false;
        });
        return;
      }
    } catch (e) {
      debugPrint("Internet failed, switching to offline mode...");
    }

    // PLAN B: Offline Fallback
    try {
      final String localData = await rootBundle.loadString('assets/data.json');
      final List<dynamic> jsonList = json.decode(localData);

      final localMatch = jsonList.firstWhere(
            (element) => element['word'].toString().toLowerCase() == word.toLowerCase(),
        orElse: () => null,
      );

      if (localMatch != null) {
        setState(() {
          _data = localMatch;
          if (!_history.contains(word)) _history.insert(0, word);
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Offline Mode: Data loaded from local assets")),
          );
        }
      } else {
        throw "Word not found";
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Word not found online or offline!")),
        );
      }
    }
  }

  String? _getExample() {
    try {
      for (var meaning in _data!['meanings']) {
        for (var definition in meaning['definitions']) {
          if (definition['example'] != null) {
            return definition['example'];
          }
        }
      }
    } catch (e) {
      return null;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    String? example = _data != null ? _getExample() : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text("English Dictionary"),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: "Search English word...",
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => _lookupWord(_controller.text),
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: _lookupWord,
            ),
            if (_history.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: _history
                    .map((w) => ActionChip(
                    label: Text(w),
                    onPressed: () {
                      _controller.text = w;
                      _lookupWord(w);
                    }))
                    .toList(),
              ),
            ],
            if (_isLoading)
              const Padding(
                  padding: EdgeInsets.only(top: 20),
                  child: LinearProgressIndicator()),
            if (_data != null && !_isLoading) ...[
              const SizedBox(height: 30),
              Text(_data!['word'].toUpperCase(),
                  style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo)),
              Text(_data!['phonetic'] ?? '',
                  style: const TextStyle(
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey)),
              const Divider(height: 40),
              const Text("DEFINITION",
                  style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.2)),
              Text(_data!['meanings'][0]['definitions'][0]['definition'],
                  style: const TextStyle(fontSize: 16)),
              if (example != null) ...[
                const SizedBox(height: 20),
                const Text("EXAMPLE",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange)),
                Container(
                  padding: const EdgeInsets.all(10),
                  width: double.infinity,
                  decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8)),
                  child: Text("\"$example\"",
                      style: const TextStyle(
                          fontSize: 16, fontStyle: FontStyle.italic)),
                ),
              ],
              if (_data!['meanings'][0]['synonyms'] != null &&
                  (_data!['meanings'][0]['synonyms'] as List).isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text("SYNONYMS",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: (_data!['meanings'][0]['synonyms'] as List)
                      .take(5)
                      .map((s) => Chip(
                    label: Text(s),
                    backgroundColor: Colors.green.withOpacity(0.1),
                    side: BorderSide.none,
                  ))
                      .toList(),
                ),
              ],
              if (_data!['meanings'][0]['antonyms'] != null &&
                  (_data!['meanings'][0]['antonyms'] as List).isNotEmpty) ...[
                const SizedBox(height: 20),
                const Text("ANTONYMS",
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: (_data!['meanings'][0]['antonyms'] as List)
                      .take(5)
                      .map((a) => Chip(
                    label: Text(a),
                    backgroundColor: Colors.red.withOpacity(0.1),
                    side: BorderSide.none,
                  ))
                      .toList(),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}