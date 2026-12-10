import 'package:flutter_test/flutter_test.dart';
import 'package:it_master/knowledge_content.dart';

void main() {
  test('Офлайн-пакет содержит материалы для всех 15 разделов', () {
    const categories = {
      'Windows 10/11',
      'Astra Linux',
      'Витакор',
      'Программы СФР',
      '1С',
      'CryptoPro',
      'СБИС',
      'ФРМО',
      'ФРМР',
      'Контур',
      'Сетевые проблемы',
      'Принтеры и сканеры',
      'Microsoft Office',
      'Сочетания клавиш',
      'Другое',
    };
    final present = KnowledgeOfflineContent.guides
        .map((guide) => guide['category'])
        .whereType<String>()
        .toSet();

    expect(present, containsAll(categories));
    expect(KnowledgeOfflineContent.guides.length, greaterThanOrEqualTo(15));
  });

  test('Каждая офлайн-инструкция имеет текст, FAQ и источник', () {
    for (final guide in KnowledgeOfflineContent.guides) {
      expect(guide['title']?.trim().isNotEmpty, isTrue);
      expect(guide['body']?.trim().isNotEmpty, isTrue,
          reason: guide['title']);
      expect(guide['faq']?.trim().isNotEmpty, isTrue,
          reason: guide['title']);
      expect(guide['source_url']?.startsWith('https://'), isTrue,
          reason: guide['title']);
    }
  });

  test('Названия офлайн-инструкций уникальны внутри категории', () {
    final keys = KnowledgeOfflineContent.guides
        .map((guide) => '${guide['category']}::${guide['title']}')
        .toList();
    expect(keys.toSet().length, keys.length);
  });
}
