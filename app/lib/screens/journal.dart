import 'package:flutter/widgets.dart';
import 'package:iching_content/iching_content.dart';
import 'package:iching_core/iching_core.dart';
import 'package:iching_journal/iching_journal.dart';

import '../app.dart';
import '../language.dart';
import '../theme.dart';
import '../widgets/calendar.dart';
import '../widgets/controls.dart';
import '../widgets/hexagram.dart';
import '../widgets/ink_field.dart';
import '../widgets/passage.dart';
import '../widgets/sheet.dart';
import '../widgets/tags.dart';
import 'hexagrams.dart';
import 'record.dart';

/// The saved readings, the latest first, and the ways to find one.
class JournalScreen extends StatefulWidget {
  /// The journal.
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

/// The two ends of a search by date.
enum _End { from, to }

class _JournalScreenState extends State<JournalScreen> {
  final TextEditingController _words = TextEditingController();
  Set<Tag> _tags = const {};
  final Map<_End, Day> _days = {};
  int? _cast, _transformed;

  /// Whose calendar is open.
  _End? _open;

  @override
  void initState() {
    super.initState();
    _words.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  Search get _search => Search(
    words: _words.text,
    tags: _tags,
    from: _days[_End.from],
    to: _days[_End.to],
    cast: _cast,
    transformed: _transformed,
  );

  void _clear() {
    _words.clear();
    setState(() {
      _tags = const {};
      _days.clear();
      _cast = _transformed = _open = null;
    });
  }

  Future<void> _choose(void Function(int? number) set) async {
    final number = await Navigator.push(
      context,
      SheetRoute<int>((_) => const HexagramsScreen.choose()),
    );
    if (number == null || !mounted) return;
    setState(() => set(number == HexagramsScreen.anyHexagram ? null : number));
  }

  @override
  Widget build(BuildContext context) {
    final journal = AppScope.of(context, listen: false).journal;
    return ListenableBuilder(
      listenable: journal,
      builder: (context, _) {
        final ink = Ink.of(context);
        final phrases = Texts.of(context).phrases;
        final (records, problem) = journal.records;
        final search = _search;
        final found = search.among(records);
        Widget words(Phrase phrase) =>
            Text(phrases(phrase), style: ink.text(19, color: ink.soft));
        return Sheet(
          rowCount: found.length,
          row: (_, index) => _Row(found[index]),
          children: [
            const SizedBox(height: 14),
            PageTitle(phrases(Phrase.journal)),
            const SizedBox(height: 18),
            if (problem != null)
              ProblemText(problem)
            else if (records.isEmpty)
              words(Phrase.journalEmpty)
            else ...[
              InkField(
                controller: _words,
                hint: phrases(Phrase.searchField),
                longest: 200,
                oneLine: true,
              ),
              const Rule(seed: 5),
              FoldingSection(
                title: phrases(Phrase.filters),
                children: _filters(context),
              ),
              if (!search.isEmpty) ...[
                Semantics(
                  liveRegion: true,
                  child: found.isEmpty
                      ? words(Phrase.nothingFound)
                      : Text(
                          phrases(Phrase.found, {'n': found.length}),
                          style: ink.text(17, color: ink.soft),
                        ),
                ),
                TextAction(phrases(Phrase.clearFilters), onPressed: _clear),
              ],
              const SizedBox(height: 6),
            ],
          ],
        );
      },
    );
  }

  List<Widget> _filters(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    Widget label(Phrase phrase) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Text(
        phrases(phrase),
        style: ink.text(18, color: ink.soft, strong: true),
      ),
    );
    Widget hexagram(Phrase phrase, int? number, void Function(int?) set) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            label(phrase),
            TextAction(
              number == null
                  ? phrases(Phrase.anyHexagram)
                  : nameOf(Hexagram.byNumber(number), texts),
              size: 19,
              onPressed: () => _choose(set),
            ),
          ],
        );
    Widget end(_End end, Phrase phrase) {
      final day = _days[end];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label(phrase),
          TextAction(
            day == null
                ? phrases(Phrase.anyDate)
                : phrases.date(day.asDateTime),
            size: 19,
            expanded: _open == end,
            onPressed: () => setState(() => _open = _open == end ? null : end),
          ),
          if (_open == end) ...[
            if (day != null)
              TextAction(
                phrases(Phrase.anyDate),
                color: ink.soft,
                onPressed: () => setState(() {
                  _days.remove(end);
                  _open = null;
                }),
              ),
            Calendar(
              selected: (day ?? _today).asDateTime,
              today: _today.asDateTime,
              onSelected: (day) => setState(() => _days[end] = Day.of(day)),
            ),
          ],
        ],
      );
    }

    return [
      label(Phrase.topics),
      TagPicker(
        chosen: _tags,
        onChanged: (tags) => setState(() => _tags = tags),
      ),
      hexagram(Phrase.castHexagram, _cast, (number) => _cast = number),
      hexagram(
        Phrase.transformedHexagram,
        _transformed,
        (number) => _transformed = number,
      ),
      end(_End.from, Phrase.dateFrom),
      end(_End.to, Phrase.dateTo),
    ];
  }

  Day get _today => Day.of(AppScope.of(context, listen: false).now());
}

/// One reading in the list.
class _Row extends StatelessWidget {
  const _Row(this.record);

  final ReadingRecord record;

  @override
  Widget build(BuildContext context) {
    final ink = Ink.of(context);
    final texts = Texts.of(context);
    final phrases = texts.phrases;
    final ReadingRecord(:consultation, :remarks) = record;
    final cast = consultation.reading.cast;
    final asked = remarks.question.isNotEmpty;
    return Press(
      onPressed: () => Navigator.push(
        context,
        SheetRoute<void>((_) => RecordScreen(record.id)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: ExcludeSemantics(child: SmallHexagram(cast.pattern)),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    asked ? remarks.question : phrases(Phrase.noQuestion),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ink.text(
                      20,
                      height: 1.25,
                      italic: asked,
                      color: asked ? ink.ink : ink.soft,
                    ),
                  ),
                  Text(nameOf(cast, texts), style: ink.text(17, height: 1.35)),
                  Text(
                    phrases.date(consultation.day.asDateTime),
                    style: ink.text(17, color: ink.soft, height: 1.35),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
