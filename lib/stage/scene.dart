import 'dart:ui';

import '../models/animal.dart';
import '../models/animal_traits.dart';
import '../nature/home_look.dart';

/// The landscapes an animal can stand in. Every home has one; the sea has
/// two, because a seagull does not live below the water nor a shark above it.
enum Scene {
  house(
    AnimalHome.house,
    blades: [Color(0xFF4E9A35), Color(0xFF6DB046), Color(0xFF8CCB5E)],
  ),
  farm(
    AnimalHome.farm,
    blades: [Color(0xFF5E9B34), Color(0xFF86B53F), Color(0xFFCDA33A)],
  ),
  city(
    AnimalHome.city,
    blades: [Color(0xFF5C9A44), Color(0xFF78B356), Color(0xFF93C76C)],
    bladeHeight: .6,
  ),
  meadow(
    AnimalHome.meadow,
    blades: [Color(0xFF5FA52F), Color(0xFF84BD34), Color(0xFFA8D94E)],
  ),
  lake(
    AnimalHome.lake,
    blades: [Color(0xFF3C8E5A), Color(0xFF55A85A), Color(0xFF82BE57)],
    bladeHeight: 1.15,
    dust: Color(0xFFDDF6F4),
  ),
  forest(
    AnimalHome.forest,
    blades: [Color(0xFF2F6E25), Color(0xFF3F8A35), Color(0xFF63A84A)],
    leaves: [Color(0xFF7DA93A), Color(0xFFC98A2B)],
  ),
  jungle(
    AnimalHome.jungle,
    blades: [Color(0xFF17603A), Color(0xFF237A48), Color(0xFF46A35A)],
    bladeHeight: 1.2,
    leaves: [Color(0xFF3FA04F), Color(0xFF9BC53D)],
  ),
  savanna(
    AnimalHome.savanna,
    blades: [
      Color(0xFFB9741A),
      Color(0xFFD9962A),
      Color(0xFFF2BD4A),
      Color(0xFFC98420),
    ],
    leaves: [Color(0xFF7DA93A), Color(0xFFE08A1E)],
  ),
  desert(
    AnimalHome.desert,
    blades: [Color(0xFFB89350), Color(0xFF9FA052), Color(0xFFD0AE6B)],
    bladeHeight: .55,
    leaves: [Color(0xFFC9A25A), Color(0xFFB58A45)],
  ),
  shore(AnimalHome.sea, dust: Color(0xFFE4F8FD), leaves: []),
  deep(
    AnimalHome.sea,
    blades: [Color(0xFF1F8A74), Color(0xFF2FA58A), Color(0xFF5B6FC2)],
    bladeHeight: 1.25,
    dust: Color(0xFFD5F6FF),
    leaves: [],
    underWater: true,
  ),
  mountain(
    AnimalHome.mountain,
    blades: [Color(0xFF6F8B4A), Color(0xFF8AA35C), Color(0xFFA9B878)],
    bladeHeight: .6,
    leaves: [Color(0xFF9DB36A), Color(0xFFC2A25F)],
  ),
  ice(AnimalHome.ice, dust: Color(0xFFFFFFFF), leaves: []);

  const Scene(
    this.home, {
    this.blades = const [],
    this.bladeHeight = 1,
    this.dust = const Color(0xFFFFE8B8),
    this.leaves = const [Color(0xFF7DA93A), Color(0xFFB9D86A)],
    this.underWater = false,
  });

  final AnimalHome home;

  /// The colours of the plants in front; none where nothing grows.
  final List<Color> blades;

  /// How high they are next to the grass of the savanna.
  final double bladeHeight;

  /// What a hop and a loud voice throw up: dust, drops, snow or bubbles.
  final Color dust;

  /// What the voice blows away; none where no leaves are.
  final List<Color> leaves;

  /// Dust rises as bubbles, and everything moves more slowly.
  final bool underWater;

  /// Made by scripts/art/scenes.py.
  String get picture => 'assets/scenes/$name.webp';

  /// What an animal hides behind here. Made by scripts/art/cutouts.py.
  String get hides => switch (this) {
        house || city || meadow => 'assets/props/bush.webp',
        farm || savanna => 'assets/props/grass.webp',
        lake => 'assets/props/reeds.webp',
        forest || jungle => 'assets/props/ferns.webp',
        desert => 'assets/props/desert_rocks.webp',
        shore => 'assets/props/wave.webp',
        deep => 'assets/props/coral.webp',
        mountain => 'assets/props/boulders.webp',
        ice => 'assets/props/snow.webp',
      };

  /// Plants and water sway; stones and snow lie still.
  bool get hidesSway => this != desert && this != mountain && this != ice;

  HomeLook get look => HomeLook.of(home);

  static const _divers = {
    'clownfish',
    'shark',
    'seahorse',
    'starfish',
    'sea_turtle',
  };

  static Scene of(Animal animal) => switch (animal.home) {
        AnimalHome.sea => _divers.contains(animal.name) ? deep : shore,
        final home => values.firstWhere((scene) => scene.home == home),
      };
}
