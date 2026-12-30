import 'dart:convert';
import 'dart:io';

import 'package:iching_content/iching_content.dart';
import 'package:iching_content/validation.dart';
import 'package:test/test.dart';

Json json(String path) =>
    jsonDecode(File('../../content/$path').readAsStringSync()) as Json;

/// The checks themselves: each must fail when it should.
void main() {
  final omens = OmenTable.fromJson(json('omens.json'));

  List<String> compare(
    String chinese,
    String rendering, {
    String at = '99.1',
  }) => omens.compare(
    place: at,
    chinese: chinese,
    rendering: rendering,
    language: 'pt-PT',
  );

  group('omens', () {
    test('the table has every formula of the specification', () {
      expect(
        omens.omens.map((omen) => omen.chinese),
        containsAll(
          '元亨 亨 利貞 貞吉 元吉 大吉 吉 終吉 无咎 悔亡 无悔 悔 吝 厲 凶 无不利 无攸利 '
                  '利涉大川 利見大人 利有攸往 有孚 勿用'
              .split(' '),
        ),
      );
    });

    test('every language has a different term for each formula', () {
      for (final language in ['pt-PT', 'en-GB']) {
        final terms = omens.omens.map((omen) => omen.terms[language]);
        expect(terms, everyElement(isNotNull));
        expect(terms.toSet(), hasLength(omens.omens.length));
      }
    });

    test('the longest formula wins', () {
      expect('${omens.inChinese('元亨，利貞。元吉，无不利，悔亡。')}', '[元亨, 利貞, 元吉, 无不利, 悔亡]');
    });

    test('a faithful rendering passes', () {
      expect(
        compare(
          '苦節，貞凶，悔亡。',
          'Medida amarga. Firmeza e retidão: infortúnio. O arrependimento desaparece.',
        ),
        isEmpty,
      );
    });

    test('a missing, added, reversed or misplaced omen fails', () {
      expect(compare('不出門庭，凶。', 'Não sair do pátio.'), hasLength(1));
      expect(compare('包羞。', 'Vergonha guardada. Infortúnio.'), hasLength(1));
      expect(compare('不出門庭，凶。', 'Não sair. Boa fortuna.'), hasLength(1));
      expect(
        compare('不利君子貞。', 'É favorável à firmeza e retidão.'),
        hasLength(1),
      );
      expect(
        compare(
          '貞凶，悔亡。',
          'O arrependimento desaparece. Firmeza e retidão: infortúnio.',
        ),
        hasLength(1),
      );
    });

    test('an omen in words that nobody approved fails', () {
      expect(compare('吉。', 'Boa fortuna. Muita sorte.'), hasLength(1));
      expect(compare('无咎。', 'Ninguém é culpado.'), hasLength(2));
    });

    test('an exception is only for its place and needs its words', () {
      expect(omens.inChinese('勿用師。', place: '11.6'), isEmpty);
      expect(omens.inChinese('勿用師。', place: '7.1'), hasLength(1));
      expect(() => omens.inChinese('吉。', place: '11.6'), throwsStateError);
    });
  });

  group('forbidden words', () {
    final pt = Lexicon.fromJson(json('lexicon/pt-PT.json'));
    final en = Lexicon.fromJson(json('lexicon/en-GB.json'));

    test('Brazilian words and forms are caught', () {
      for (final text in [
        'Toque na tela',
        'Salvar a leitura',
        'Você pode',
        'A linha está mudando',
        'Está sempre mudando',
        'o usuário',
        'econômico',
        'A gente vai',
      ]) {
        expect(pt.check(text), isNotEmpty, reason: text);
      }
    });

    test('good Portuguese is not', () {
      for (final text in [
        'A linha está a mudar',
        'Guarde a leitura no telemóvel',
        'Atrás do estrela', // «tela» inside a word
        'Está ainda longe',
        'Quando está bem',
        'Está lá quando a chamam',
        'A gente da terra', // the people of the town, not «nós»
      ]) {
        expect(pt.check(text), isEmpty, reason: text);
      }
    });

    test('Baynes, American spelling and prediction are caught', () {
      for (final text in [
        'Perseverance furthers.',
        'No blame.',
        'the color of the earth',
        'to recognize',
        'You will meet someone',
      ]) {
        expect(en.check(text), isNotEmpty, reason: text);
      }
      expect(en.check('to recognise its colour, and the size of it'), isEmpty);
    });
  });

  test('sources must be named, Chinese among them, and exist', () {
    expect(checkBasis(['zh:60.6', 'wilhelm:60.6'], 'x', hexagram: 60), isEmpty);
    expect(checkBasis([], 'x'), isNotEmpty);
    expect(checkBasis(['wilhelm:60.6'], 'x'), isNotEmpty);
    expect(checkBasis(['zh:60.7'], 'x'), isNotEmpty);
    expect(checkBasis(['baynes:60.6', 'zh:60'], 'x'), isNotEmpty);
    expect(checkBasis(['zh:59.6'], 'x', hexagram: 60), isNotEmpty);
  });

  test('words are counted as a reader counts them', () {
    expect(countWords('Há de lamentar-se. «Sem culpa», diz a linha 3.'), 9);
  });
}
