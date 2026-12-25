import '../models/animal.dart';
import '../models/animal_traits.dart';
import '../repositories/animal_repository.dart';
import '../stage/scene.dart';

/// The homes in the order of the walk round the planet: from the door of the
/// house out to the ice, neighbours looking alike.
const List<AnimalHome> walk = [
  AnimalHome.house,
  AnimalHome.farm,
  AnimalHome.city,
  AnimalHome.meadow,
  AnimalHome.lake,
  AnimalHome.forest,
  AnimalHome.jungle,
  AnimalHome.savanna,
  AnimalHome.desert,
  AnimalHome.sea,
  AnimalHome.mountain,
  AnimalHome.ice,
];

/// A place in a home where a few of its animals are met together.
class Stop {
  const Stop(this.scene, this.animals);

  final Scene scene;
  final List<Animal> animals;

  /// More would stand on each other's feet on a small phone.
  static const int most = 6;
}

final Map<AnimalHome, List<Stop>> _stops = {
  for (final home in AnimalHome.values)
    home: [
      for (final scene in Scene.values)
        if (scene.home == home) ..._divided(scene),
    ],
};

/// The stops of [home], the animals of the map first.
List<Stop> stopsOf(AnimalHome home) => _stops[home]!;

/// The animals of [home] in the order in which they are met.
List<Animal> animalsOf(AnimalHome home) =>
    [for (final stop in stopsOf(home)) ...stop.animals];

Iterable<Stop> _divided(Scene scene) sync* {
  final here = [
    for (final animal in AnimalRepository.animals)
      if (Scene.of(animal) == scene) animal,
  ];
  final guests = scene.look.guests;
  final animals = [
    for (final name in guests) ...here.where((animal) => animal.name == name),
    ...here.where((animal) => !guests.contains(animal.name)),
  ];
  final stops = (animals.length / Stop.most).ceil();
  for (var i = 0; i < stops; i++) {
    yield Stop(
      scene,
      List.unmodifiable(animals.sublist(
        animals.length * i ~/ stops,
        animals.length * (i + 1) ~/ stops,
      )),
    );
  }
}
