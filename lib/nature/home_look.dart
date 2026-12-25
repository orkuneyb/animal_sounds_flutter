import 'dart:ui';

import '../models/animal_traits.dart';

/// Ground, sky and guests of one home: what the map, the walk, the stage and
/// the album page of that home are painted with.
class HomeLook {
  const HomeLook._({
    required this.ground,
    required this.shade,
    required this.sky,
    required this.haze,
    required this.guests,
  });

  final Color ground;

  /// The same ground a little deeper.
  final Color shade;
  final Color sky;

  /// The sky where it meets the ground.
  final Color haze;

  /// The two animals of this home that stand on the map.
  final List<String> guests;

  static HomeLook of(AnimalHome home) => switch (home) {
        AnimalHome.house => const HomeLook._(
            ground: Color(0xFF8CCB5E),
            shade: Color(0xFF6DB046),
            sky: Color(0xFF8AD0F2),
            haze: Color(0xFFE2F5FB),
            guests: ['dog', 'cat'],
          ),
        AnimalHome.farm => const HomeLook._(
            ground: Color(0xFFE6C35A),
            shade: Color(0xFFCDA33A),
            sky: Color(0xFF8FD3F4),
            haze: Color(0xFFFDF3D0),
            guests: ['cow', 'rooster'],
          ),
        AnimalHome.city => const HomeLook._(
            ground: Color(0xFFB9C4B0),
            shade: Color(0xFF99A78F),
            sky: Color(0xFFA6CBE6),
            haze: Color(0xFFEFF3F2),
            guests: ['pigeon', 'sparrow'],
          ),
        AnimalHome.meadow => const HomeLook._(
            ground: Color(0xFFA8D94E),
            shade: Color(0xFF84BD34),
            sky: Color(0xFF9BDCF5),
            haze: Color(0xFFF1FBD8),
            guests: ['bee', 'butterfly'],
          ),
        AnimalHome.lake => const HomeLook._(
            ground: Color(0xFF5CBFB9),
            shade: Color(0xFF3FA39E),
            sky: Color(0xFF9ADBEA),
            haze: Color(0xFFE3F7F2),
            guests: ['frog', 'duck'],
          ),
        AnimalHome.forest => const HomeLook._(
            ground: Color(0xFF4F9E45),
            shade: Color(0xFF3A8235),
            sky: Color(0xFF9CD3C9),
            haze: Color(0xFFE0F2D9),
            guests: ['bear', 'owl'],
          ),
        AnimalHome.jungle => const HomeLook._(
            ground: Color(0xFF2F8A55),
            shade: Color(0xFF217043),
            sky: Color(0xFF7CCBB4),
            haze: Color(0xFFD6F2D2),
            guests: ['tiger', 'parrot'],
          ),
        AnimalHome.savanna => const HomeLook._(
            ground: Color(0xFFF0B642),
            shade: Color(0xFFD9962A),
            sky: Color(0xFFFFC46B),
            haze: Color(0xFFFFF0C2),
            guests: ['lion', 'elephant'],
          ),
        AnimalHome.desert => const HomeLook._(
            ground: Color(0xFFEFC98B),
            shade: Color(0xFFDDAE68),
            sky: Color(0xFFFFD79A),
            haze: Color(0xFFFFF3DC),
            guests: ['camel', 'fennec_fox'],
          ),
        AnimalHome.sea => const HomeLook._(
            ground: Color(0xFF3FA9DC),
            shade: Color(0xFF2B8FC4),
            sky: Color(0xFF8FD8F5),
            haze: Color(0xFFE4F8FD),
            guests: ['dolphin', 'whale'],
          ),
        AnimalHome.mountain => const HomeLook._(
            ground: Color(0xFF9AA08E),
            shade: Color(0xFF7E8574),
            sky: Color(0xFFA9CDEB),
            haze: Color(0xFFF0F5F8),
            guests: ['eagle', 'ibex'],
          ),
        AnimalHome.ice => const HomeLook._(
            ground: Color(0xFFDCEEF8),
            shade: Color(0xFFB9DAEC),
            sky: Color(0xFF9CC9EE),
            haze: Color(0xFFF4FBFF),
            guests: ['penguin', 'polar_bear'],
          ),
      };
}
