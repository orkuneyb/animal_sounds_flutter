import 'dart:convert';
import 'dart:math';

import 'package:animal_sounds_flutter/models/animal.dart';
import 'package:animal_sounds_flutter/nature/paper.dart';
import 'package:animal_sounds_flutter/nature/paper_page.dart';
import 'package:animal_sounds_flutter/repositories/animal_repository.dart';
import 'package:animal_sounds_flutter/widgets/animal_picture.dart';
import 'package:animal_sounds_flutter/widgets/whole_words.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/foundation.dart' show Unicode;
import 'package:flutter/material.dart';

/// One photo or sound credit, as stored in `assets/credits.json`.
class Credit {
  const Credit({
    required this.animal,
    required this.kind,
    required this.author,
    required this.license,
    required this.licenseUrl,
    this.putTogether = false,
  });

  factory Credit.fromJson(Map<String, dynamic> json) => Credit(
        animal: json['animal'] as String,
        kind: json['kind'] as String,
        author: json['author'] as String? ?? '',
        license: json['license'] as String? ?? '',
        licenseUrl: json['license_url'] as String? ?? '',
        putTogether: json['put_together'] == true,
      );

  /// Animal key, as in [AnimalRepository].
  final String animal;

  /// `image` or `sound`.
  final String kind;
  final String author;
  final String license;
  final String licenseUrl;

  /// The sound was put together from several, so it is no recording of the
  /// animal; [author] names who made the parts.
  final bool putTogether;

  /// Author, licence and, for attribution licences, the licence address.
  /// The licence is left out when the author already says it, as in
  /// "AI-generated (Tool)".
  String get line {
    final url = licenseUrl
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'/$'), '');
    final needsLink = license.toUpperCase().startsWith('CC BY');
    final isRepeated = author == license || author.startsWith('$license (');
    return [
      if (author.isNotEmpty) author,
      if (license.isNotEmpty && !isRepeated) license,
      if (needsLink && url.isNotEmpty) url,
    ].join(' · ');
  }

  /// Licence value of a sound that was generated instead of recorded.
  static const generated = 'AI-generated';

  static Future<List<Credit>> load(AssetBundle bundle) async {
    final text = await bundle.loadString('assets/credits.json');
    return [
      for (final item in jsonDecode(text) as List<dynamic>)
        Credit.fromJson(item as Map<String, dynamic>),
    ];
  }
}

/// "Sources and licences": who took each photo and recorded each sound, and
/// under which licence it is used. The attribution licences require this
/// page. Full source links are kept in docs/credits/credits.json.
class CreditsPage extends StatefulWidget {
  const CreditsPage({super.key});

  @override
  State<CreditsPage> createState() => _CreditsPageState();
}

class _CreditsPageState extends State<CreditsPage> {
  late final Future<List<Credit>> _credits =
      Credit.load(DefaultAssetBundle.of(context));

  @override
  Widget build(BuildContext context) => PaperPage(
        title: 'sound_credits'.tr(),
        child: FutureBuilder<List<Credit>>(
          future: _credits,
          builder: (context, snapshot) => switch (snapshot.data) {
            null => const Center(child: CircularProgressIndicator()),
            final credits => _buildList(credits),
          },
        ),
      );

  Widget _buildList(List<Credit> credits) {
    final byAnimal = <String, List<Credit>>{};
    for (final credit in credits) {
      byAnimal.putIfAbsent(credit.animal, () => []).add(credit);
    }
    // In the app's own animal order; animals without a credit are left out.
    final animals = [
      for (final animal in AnimalRepository.animals)
        if (byAnimal.containsKey(animal.name)) animal,
    ];
    return LayoutBuilder(
      builder: (context, room) => ListView.builder(
        // No wider than can be read well.
        padding: EdgeInsets.fromLTRB(
            max(16, (room.maxWidth - 620) / 2), 8,
            max(16, (room.maxWidth - 620) / 2), 24),
        itemCount: animals.length + 1,
        itemBuilder: (context, i) => Padding(
          padding: EdgeInsets.only(bottom: i == 0 ? 16 : 10),
          child: i == 0
              ? PaperSheet(
                  seed: 5,
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 16),
                  child:
                      Text('sound_credits_note'.tr(), style: readText(15)),
                )
              : _CreditTile(animals[i - 1], byAnimal[animals[i - 1].name]!),
        ),
      ),
    );
  }
}

/// One animal and who its photo and its sound come from.
class _CreditTile extends StatelessWidget {
  const _CreditTile(this.animal, this.credits);

  final Animal animal;
  final List<Credit> credits;

  /// The text of one credit. Names and licences are Latin text; isolated,
  /// their brackets stay in place in Arabic.
  static String _text(Credit credit) {
    String isolated(String text) => '${Unicode.LRI}$text${Unicode.PDI}';
    if (credit.putTogether) {
      return '${'put_together_sound'.tr()} · ${isolated(credit.line)}';
    }
    if (credit.license != Credit.generated) return isolated(credit.line);

    // That a sound is generated is said in the parent's language, once.
    final label = 'ai_generated_sound'.tr();
    if (credit.author.startsWith(label)) return isolated(credit.author);
    return [
      label,
      if (credit.author.isNotEmpty) isolated(credit.author),
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) => PaperTile(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox.square(
              dimension: 48,
              child: AnimalPicture(animal.imagePath, shownWidth: 48),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(animal.name.tr(), style: inkText(17)),
                  for (final credit in credits)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      // The name of an uploader may be one long word.
                      child: WholeWords(
                        '${(credit.kind == 'image' ? 'credit_photo' : 'credit_sound').tr()}: '
                        '${_text(credit)}',
                        style: readText(14),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}
