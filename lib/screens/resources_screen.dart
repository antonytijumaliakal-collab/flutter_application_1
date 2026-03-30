import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../utils/design_constants.dart';

class ResourcesScreen extends StatefulWidget {
  const ResourcesScreen({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _ResourcesScreenState createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _loadResources();
  }

  Future<void> _loadResources() async {
    final jsonStr = await rootBundle.loadString('assets/resources.json');
    setState(() {
      _items = json.decode(jsonStr) as List<dynamic>;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Resources')),
      body: _items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _items.length,
              itemBuilder: (context, index) {
                final item = _items[index] as Map<String, dynamic>;
                return Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      DesignConstants.borderRadius,
                    ),
                  ),
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    leading: Icon(
                      item['type'] == 'podcast' ? Icons.mic : Icons.article,
                      color: DesignConstants.primary,
                    ),
                    title: Text(item['title'] ?? ''),
                    subtitle: Text(item['type'] ?? ''),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () {
                      // open in webview or external browser later
                    },
                  ),
                );
              },
            ),
    );
  }
}
