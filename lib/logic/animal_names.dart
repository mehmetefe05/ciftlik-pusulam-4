// Hayvan adı önerileri: her bölgede yetiştiricilerin sık kullandığı adlardan rastgele seçilir.
import 'dart:math' as math;

import 'region.dart';

const _names = <String, Map<String, List<String>>>{
  'tr': {
    'Dişi': [
      'Sarıkız', 'Karakız', 'Benekli', 'Pamuk', 'Nazlı', 'Gelin', 'Sultan', 'Ceylan', 'Maviş', 'Papatya', 'Menekşe', 'Lale',
      'Ala', 'Boncuk', 'Kınalı', 'Gülizar', 'Zeytin', 'Fındık', 'Duman', 'Sarıçiçek', 'Akkız', 'Karagöz', 'Yıldız', 'Güzel',
    ],
    'Erkek': [
      'Karaoğlan', 'Paşa', 'Tosun', 'Aslan', 'Kartal', 'Şimşek', 'Yavuz', 'Karabaş', 'Boz', 'Kaplan', 'Duman', 'Çakır',
      'Sarıbaş', 'Bey', 'Ağa', 'Karadağ', 'Fırtına', 'Kınalı', 'Benekli', 'Efe',
    ],
  },
  'de': {
    'Dişi': ['Berta', 'Liesl', 'Resi', 'Vroni', 'Alma', 'Heidi', 'Lotte', 'Frieda', 'Bella', 'Rosi', 'Erna', 'Gerti', 'Hilde', 'Susi', 'Toni'],
    'Erkek': ['Anton', 'Max', 'Bruno', 'Sepp', 'Hansi', 'Franz', 'Moritz', 'Bert', 'Xaver', 'Ludwig'],
  },
  'es': {
    'Dişi': ['Paloma', 'Lucera', 'Morena', 'Estrella', 'Canela', 'Linda', 'Rubia', 'Perla', 'Lola', 'Pinta', 'Manchada', 'Golondrina'],
    'Erkek': ['Moro', 'Rayo', 'Bravo', 'Lucero', 'Negro', 'Capitán', 'Trueno', 'Chato', 'Rubio', 'Valiente'],
  },
  'pt': {
    'Dişi': ['Mimosa', 'Estrela', 'Malhada', 'Pintada', 'Mansinha', 'Princesa', 'Bonita', 'Pérola', 'Faceira', 'Cigana', 'Jabuticaba', 'Morena'],
    'Erkek': ['Valente', 'Trovão', 'Tufão', 'Sultão', 'Barão', 'Brinquedo', 'Mimoso', 'Faísca', 'Malhado', 'Campeão'],
  },
  'en': {
    'Dişi': ['Daisy', 'Buttercup', 'Bluebell', 'Clover', 'Bella', 'Molly', 'Rosie', 'Primrose', 'Honey', 'Poppy', 'Maisie', 'Willow', 'Hazel'],
    'Erkek': ['Duke', 'Bruno', 'Hercules', 'Ferdinand', 'Samson', 'Rocky', 'Major', 'Teddy', 'Bertie', 'Angus'],
  },
};

/// Seçili bölgenin dilinde rastgele bir ad. [avoid] içindekiler (zaten kullanılanlar) mümkünse önerilmez.
String randomAnimalName(String sex, {Set<String> avoid = const {}, String? current}) {
  final byLang = _names[Region.current.lang] ?? _names['en']!;
  final list = byLang[sex == 'Dişi' ? 'Dişi' : 'Erkek']!;
  final fresh = list.where((n) => !avoid.contains(n.toLowerCase()) && n != current).toList();
  final pool = fresh.isEmpty ? list.where((n) => n != current).toList() : fresh;
  return pool[math.Random().nextInt(pool.length)];
}
