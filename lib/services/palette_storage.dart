import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SavedPalette {
  final String id;
  final String query;
  final List<String> hexColors;
  final List<String> colorNames;
  final String date;

  SavedPalette({
    required this.id,
    required this.query,
    required this.hexColors,
    required this.colorNames,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'query': query,
    'hexColors': hexColors,
    'colorNames': colorNames,
    'date': date,
  };

  factory SavedPalette.fromJson(Map<String, dynamic> json) => SavedPalette(
    id: json['id'],
    query: json['query'],
    hexColors: List<String>.from(json['hexColors']),
    colorNames: List<String>.from(json['colorNames']),
    date: json['date'],
  );
}

class PaletteStorage {
  static const _key = 'saved_palettes_v1';

  static Future<List<SavedPalette>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(_key);
    if (str == null) return [];
    final List<dynamic> data = json.decode(str);
    return data.map((j) => SavedPalette.fromJson(j)).toList();
  }

  static Future<void> save(List<SavedPalette> palettes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      json.encode(palettes.map((p) => p.toJson()).toList()),
    );
  }
}
