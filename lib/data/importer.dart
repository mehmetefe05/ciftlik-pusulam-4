// Excel (.xlsx) veya CSV dosyasından hayvan listesi içe aktarma.
// TÜRKVET / il-ilçe müdürlüğü listeleri gibi dosyalarda sütun adları farklı olabilir; başlıklar
// anahtar kelimelerle eşleştirilir, kullanıcı önizlemede kontrol eder.
import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';

import '../logic/format.dart';
import '../logic/nutrition.dart' show normalize;
import 'models.dart';

/// İçe aktarılabilecek alanlar.
enum ImportField { tag, name, species, breed, sex, birth, entry, mother, group, weight, ignore }

class ImportTable {
  final List<String> headers;
  final List<List<String>> rows;
  final List<ImportField> fields; // her sütun için tahmin edilen alan
  const ImportTable(this.headers, this.rows, this.fields);
}

class AnimalImporter {
  /// Dosya seçtirir ve ilk sayfayı okur. Vazgeçilirse null; okunamazsa hata fırlatır.
  static Future<ImportTable?> pick() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['xlsx', 'csv', 'txt'], withData: true);
    if (res == null || res.files.isEmpty) return null;
    final f = res.files.first;
    final bytes = f.bytes ?? (f.path == null ? null : await File(f.path!).readAsBytes());
    if (bytes == null) throw const FormatException('read');
    final name = (f.name).toLowerCase();
    final grid = name.endsWith('.xlsx') ? _readXlsx(bytes) : _readCsv(bytes);
    return fromGrid(grid);
  }

  static ImportTable? fromGrid(List<List<String>> grid) {
    // Başlık satırı: ilk 10 satır içinde en çok alanı tanınan satır
    var best = -1, bestScore = 0;
    for (var i = 0; i < grid.length && i < 10; i++) {
      final score = grid[i].map(guessField).where((f) => f != ImportField.ignore).length;
      if (score > bestScore) {
        best = i;
        bestScore = score;
      }
    }
    if (best < 0) return null;
    final headers = grid[best];
    final fields = headers.map(guessField).toList();
    // Aynı alan iki sütuna düştüyse ikincisini yok say
    final used = <ImportField>{};
    for (var i = 0; i < fields.length; i++) {
      if (fields[i] == ImportField.ignore) continue;
      if (used.contains(fields[i])) {
        fields[i] = ImportField.ignore;
      } else {
        used.add(fields[i]);
      }
    }
    final rows = <List<String>>[];
    for (final r in grid.skip(best + 1)) {
      if (r.every((c) => c.trim().isEmpty)) continue;
      rows.add([for (var i = 0; i < headers.length; i++) i < r.length ? r[i].trim() : '']);
    }
    return ImportTable(headers, rows, fields);
  }

  static List<List<String>> _readXlsx(List<int> bytes) {
    final x = Excel.decodeBytes(bytes);
    if (x.tables.isEmpty) return [];
    final sheet = x.tables[x.tables.keys.first]!;
    return [
      for (final row in sheet.rows) [for (final cell in row) _cellText(cell?.value)],
    ];
  }

  static String _cellText(CellValue? v) {
    if (v == null) return '';
    if (v is IntCellValue) return '${v.value}';
    if (v is DoubleCellValue) {
      final d = v.value;
      return d == d.roundToDouble() ? '${d.round()}' : '$d';
    }
    if (v is DateCellValue) return toIso(DateTime(v.year, v.month, v.day));
    if (v is DateTimeCellValue) return toIso(DateTime(v.year, v.month, v.day));
    return v.toString();
  }

  static List<List<String>> _readCsv(List<int> bytes) {
    String text;
    try {
      text = utf8.decode(bytes);
    } catch (_) {
      text = latin1.decode(bytes);
    }
    if (text.startsWith('﻿')) text = text.substring(1);
    final lines = const LineSplitter().convert(text).where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) return [];
    final head = lines.first;
    final sep = head.contains(';') ? ';' : (head.contains('\t') ? '\t' : ',');
    List<String> split(String line) {
      final out = <String>[];
      final b = StringBuffer();
      var q = false;
      for (var i = 0; i < line.length; i++) {
        final ch = line[i];
        if (ch == '"') {
          if (q && i + 1 < line.length && line[i + 1] == '"') {
            b.write('"');
            i++;
          } else {
            q = !q;
          }
        } else if (ch == sep && !q) {
          out.add(b.toString());
          b.clear();
        } else {
          b.write(ch);
        }
      }
      out.add(b.toString());
      return out;
    }

    return [for (final l in lines) split(l)];
  }

  /// Sütun başlığından alan tahmini (Türkçe ve İngilizce).
  static ImportField guessField(String header) {
    final h = ' ${normalize(header)} ';
    bool has(List<String> keys) => keys.any((k) => h.contains(k));
    if (has([' ana ', ' anne ', 'ana kupe', 'anne kupe', ' dam ', 'mother'])) return ImportField.mother;
    if (has(['dogum tar', 'dogum t', 'birth', ' dt '])) return ImportField.birth;
    if (has(['giris', 'entry', 'kayit tar', 'gelis'])) return ImportField.entry;
    if (has(['kupe', 'kulak', 'hayvan no', 'hayvan kimlik', ' tag ', ' ear ', ' id '])) return ImportField.tag;
    if (has(['irk', 'breed'])) return ImportField.breed;
    if (has([' adi ', ' ad ', ' isim ', ' ismi ', ' name '])) return ImportField.name;
    if (has(['cinsiyet', ' sex ', 'gender'])) return ImportField.sex;
    if (has([' tur ', ' turu ', 'species'])) return ImportField.species;
    if (has(['grup', 'group', 'padok', 'bolme'])) return ImportField.group;
    if (has(['agirlik', 'kilo', ' kg ', 'weight', 'canli'])) return ImportField.weight;
    return ImportField.ignore;
  }

  static String? _species(String v, String fallback) {
    final n = normalize(v);
    if (n.isEmpty) return fallback;
    if (n.contains('manda') || n.contains('buffalo')) return Species.manda;
    if (n.contains('koyun') || n.contains('sheep') || n.contains('kuzu') || n.contains('koc')) return Species.koyun;
    if (n.contains('keci') || n.contains('goat') || n.contains('oglak') || n.contains('teke')) return Species.keci;
    if (n.contains('sigir') || n.contains('inek') || n.contains('cattle') || n.contains('cow') || n.contains('buzagi') || n.contains('dana') ||
        n.contains('duve') || n.contains('tosun') || n.contains('boga')) {
      return Species.sigir;
    }
    return fallback;
  }

  static String _sex(String v) {
    final n = normalize(v);
    if (n.startsWith('d') || n.startsWith('f') || n.contains('disi') || n.contains('inek') || n.contains('female') || n.contains('duve')) {
      return 'Dişi';
    }
    return 'Erkek';
  }

  /// "07.12.2026", "2026-12-07", "07/12/2026" ya da Excel gün sayısı (45678).
  static String? parseAnyDate(String v) {
    final s = v.trim();
    if (s.isEmpty) return null;
    final iso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(s);
    if (iso != null) {
      final d = DateTime(int.parse(iso[1]!), int.parse(iso[2]!), int.parse(iso[3]!));
      return toIso(d);
    }
    final n = double.tryParse(s.replaceAll(',', '.'));
    if (n != null && n > 20000 && n < 80000) {
      return toIso(DateTime(1899, 12, 30).add(Duration(days: n.floor())));
    }
    final d = parseDate(s.split(' ').first);
    return d == null ? null : toIso(d);
  }

  /// Tablodaki satırları hayvana çevirir. Küpesi olmayan satırlar atlanır.
  static List<Animal> toAnimals(ImportTable t, {required String defaultSpecies, required String defaultGroup, String? entryDate}) {
    final out = <Animal>[];
    String cell(List<String> r, ImportField f) {
      final i = t.fields.indexOf(f);
      return i < 0 || i >= r.length ? '' : r[i];
    }

    for (final r in t.rows) {
      final tag = cell(r, ImportField.tag).trim();
      if (tag.isEmpty) continue;
      final birth = parseAnyDate(cell(r, ImportField.birth));
      final entry = parseAnyDate(cell(r, ImportField.entry)) ?? entryDate ?? birth ?? toIso(today());
      final w = parseNum(cell(r, ImportField.weight));
      final g = cell(r, ImportField.group).trim();
      out.add(Animal(
        tag: tag,
        species: _species(cell(r, ImportField.species), defaultSpecies) ?? defaultSpecies,
        breed: cell(r, ImportField.breed).trim(),
        name: cell(r, ImportField.name).trim(),
        sex: _sex(cell(r, ImportField.sex)),
        birthDate: birth,
        entryDate: entry,
        entryWeight: w != null && w > 0 ? w : null,
        motherTag: cell(r, ImportField.mother).trim().toUpperCase(),
        groupName: g.isEmpty ? defaultGroup : g,
      ));
    }
    return out;
  }
}
