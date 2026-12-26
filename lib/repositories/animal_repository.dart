import '../models/animal.dart';
import '../models/animal_traits.dart';

/// Every animal in the app.
///
/// To add one: append a line at the END (never reorder; the position is the
/// saved id), add the drawing `art/animal_images/<name>.png` and run
/// `python scripts/art/webp.py <name>`, add `assets/animal_sounds/<name>.mp3`
/// once its sound exists (until then the animal is shown without a play
/// button), and add its texts to the eight files in `assets/translations`. Counts, groups, challenges and the collection
/// follow this list automatically.
class AnimalRepository {
  static final List<Animal> animals = _build([
    ('lion', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.meat, AnimalSize.bigger),
    ('elephant', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.plants, AnimalSize.bigger),
    ('tiger', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.meat, AnimalSize.bigger),
    ('dog', AnimalGroup.farm, AnimalHome.house, AnimalFood.everything, AnimalSize.same),
    ('cat', AnimalGroup.farm, AnimalHome.house, AnimalFood.meat, AnimalSize.smaller),
    ('cow', AnimalGroup.farm, AnimalHome.farm, AnimalFood.grass, AnimalSize.bigger),
    ('horse', AnimalGroup.farm, AnimalHome.farm, AnimalFood.grass, AnimalSize.bigger),
    ('rooster', AnimalGroup.birds, AnimalHome.farm, AnimalFood.seeds, AnimalSize.smaller),
    ('duck', AnimalGroup.birds, AnimalHome.lake, AnimalFood.everything, AnimalSize.smaller),
    ('pig', AnimalGroup.farm, AnimalHome.farm, AnimalFood.everything, AnimalSize.bigger),
    ('sheep', AnimalGroup.farm, AnimalHome.farm, AnimalFood.grass, AnimalSize.same),
    ('monkey', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.smaller),
    ('gorilla', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.plants, AnimalSize.bigger),
    ('penguin', AnimalGroup.birds, AnimalHome.ice, AnimalFood.fish, AnimalSize.smaller),
    ('dolphin', AnimalGroup.water, AnimalHome.sea, AnimalFood.fish, AnimalSize.bigger),
    ('whale', AnimalGroup.water, AnimalHome.sea, AnimalFood.fish, AnimalSize.bigger),
    ('zebra', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.grass, AnimalSize.bigger),
    ('giraffe', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.plants, AnimalSize.bigger),
    ('crocodile', AnimalGroup.water, AnimalHome.lake, AnimalFood.meat, AnimalSize.bigger),
    ('snake', AnimalGroup.wild, AnimalHome.forest, AnimalFood.meat, AnimalSize.smaller),
    ('owl', AnimalGroup.birds, AnimalHome.forest, AnimalFood.meat, AnimalSize.smaller),
    ('frog', AnimalGroup.small, AnimalHome.lake, AnimalFood.insects, AnimalSize.smaller),
    ('bee', AnimalGroup.small, AnimalHome.meadow, AnimalFood.nectar, AnimalSize.smaller),
    ('bear', AnimalGroup.wild, AnimalHome.forest, AnimalFood.everything, AnimalSize.bigger),
    ('wolf', AnimalGroup.wild, AnimalHome.forest, AnimalFood.meat, AnimalSize.bigger),
    ('koala', AnimalGroup.wild, AnimalHome.forest, AnimalFood.plants, AnimalSize.smaller),
    ('kangaroo', AnimalGroup.wild, AnimalHome.meadow, AnimalFood.grass, AnimalSize.bigger),
    ('camel', AnimalGroup.wild, AnimalHome.desert, AnimalFood.plants, AnimalSize.bigger),
    ('cheetah', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.meat, AnimalSize.bigger),
    ('fox', AnimalGroup.wild, AnimalHome.forest, AnimalFood.everything, AnimalSize.smaller),
    // Added in 1.5.0.
    ('goat', AnimalGroup.farm, AnimalHome.farm, AnimalFood.plants, AnimalSize.same),
    ('donkey', AnimalGroup.farm, AnimalHome.farm, AnimalFood.grass, AnimalSize.bigger),
    ('chicken', AnimalGroup.birds, AnimalHome.farm, AnimalFood.seeds, AnimalSize.smaller),
    ('turkey', AnimalGroup.birds, AnimalHome.farm, AnimalFood.seeds, AnimalSize.smaller),
    ('goose', AnimalGroup.birds, AnimalHome.lake, AnimalFood.grass, AnimalSize.smaller),
    ('parrot', AnimalGroup.birds, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.smaller),
    ('eagle', AnimalGroup.birds, AnimalHome.mountain, AnimalFood.meat, AnimalSize.smaller),
    ('crow', AnimalGroup.birds, AnimalHome.forest, AnimalFood.everything, AnimalSize.smaller),
    ('seagull', AnimalGroup.birds, AnimalHome.sea, AnimalFood.fish, AnimalSize.smaller),
    ('cuckoo', AnimalGroup.birds, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('peacock', AnimalGroup.birds, AnimalHome.forest, AnimalFood.seeds, AnimalSize.same),
    ('pigeon', AnimalGroup.birds, AnimalHome.city, AnimalFood.seeds, AnimalSize.smaller),
    ('swan', AnimalGroup.birds, AnimalHome.lake, AnimalFood.plants, AnimalSize.same),
    ('hyena', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.meat, AnimalSize.same),
    ('deer', AnimalGroup.wild, AnimalHome.forest, AnimalFood.plants, AnimalSize.bigger),
    ('panda', AnimalGroup.wild, AnimalHome.forest, AnimalFood.plants, AnimalSize.bigger),
    ('seal', AnimalGroup.water, AnimalHome.sea, AnimalFood.fish, AnimalSize.bigger),
    ('cricket', AnimalGroup.small, AnimalHome.meadow, AnimalFood.plants, AnimalSize.smaller),
    ('mouse', AnimalGroup.small, AnimalHome.house, AnimalFood.seeds, AnimalSize.smaller),
    ('squirrel', AnimalGroup.small, AnimalHome.forest, AnimalFood.seeds, AnimalSize.smaller),
    // Added with the 3D picture set; their sounds are added later.
    ('rhinoceros', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.grass, AnimalSize.bigger),
    ('hippopotamus', AnimalGroup.wild, AnimalHome.lake, AnimalFood.grass, AnimalSize.bigger),
    ('sea_turtle', AnimalGroup.water, AnimalHome.sea, AnimalFood.plants, AnimalSize.same),
    ('clownfish', AnimalGroup.water, AnimalHome.sea, AnimalFood.everything, AnimalSize.smaller),
    ('shark', AnimalGroup.water, AnimalHome.sea, AnimalFood.fish, AnimalSize.bigger),
    ('starfish', AnimalGroup.water, AnimalHome.sea, AnimalFood.meat, AnimalSize.smaller),
    ('seahorse', AnimalGroup.water, AnimalHome.sea, AnimalFood.meat, AnimalSize.smaller),
    ('stork', AnimalGroup.birds, AnimalHome.meadow, AnimalFood.meat, AnimalSize.same),
    ('canary', AnimalGroup.birds, AnimalHome.house, AnimalFood.seeds, AnimalSize.smaller),
    ('woodpecker', AnimalGroup.birds, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('flamingo', AnimalGroup.birds, AnimalHome.lake, AnimalFood.everything, AnimalSize.same),
    ('kingfisher', AnimalGroup.birds, AnimalHome.lake, AnimalFood.fish, AnimalSize.smaller),
    ('rabbit', AnimalGroup.farm, AnimalHome.farm, AnimalFood.plants, AnimalSize.smaller),
    ('chameleon', AnimalGroup.small, AnimalHome.jungle, AnimalFood.insects, AnimalSize.smaller),
    ('iguana', AnimalGroup.small, AnimalHome.jungle, AnimalFood.plants, AnimalSize.same),
    ('tortoise', AnimalGroup.small, AnimalHome.meadow, AnimalFood.plants, AnimalSize.smaller),
    ('poison_dart_frog', AnimalGroup.small, AnimalHome.jungle, AnimalFood.insects, AnimalSize.smaller),
    ('salamander', AnimalGroup.small, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('bearded_dragon', AnimalGroup.small, AnimalHome.desert, AnimalFood.everything, AnimalSize.smaller),
    ('ladybug', AnimalGroup.small, AnimalHome.meadow, AnimalFood.insects, AnimalSize.smaller),
    ('butterfly', AnimalGroup.small, AnimalHome.meadow, AnimalFood.nectar, AnimalSize.smaller),
    ('grasshopper', AnimalGroup.small, AnimalHome.meadow, AnimalFood.grass, AnimalSize.smaller),
    ('ant', AnimalGroup.small, AnimalHome.meadow, AnimalFood.everything, AnimalSize.smaller),
    ('dragonfly', AnimalGroup.small, AnimalHome.lake, AnimalFood.insects, AnimalSize.smaller),
    ('tarantula', AnimalGroup.small, AnimalHome.jungle, AnimalFood.insects, AnimalSize.smaller),
    ('rhinoceros_beetle', AnimalGroup.small, AnimalHome.forest, AnimalFood.fruit, AnimalSize.smaller),
    ('praying_mantis', AnimalGroup.small, AnimalHome.meadow, AnimalFood.insects, AnimalSize.smaller),
    ('centipede', AnimalGroup.small, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('llama', AnimalGroup.farm, AnimalHome.mountain, AnimalFood.grass, AnimalSize.bigger),
    ('alpaca', AnimalGroup.farm, AnimalHome.mountain, AnimalFood.grass, AnimalSize.bigger),
    ('bison', AnimalGroup.wild, AnimalHome.meadow, AnimalFood.grass, AnimalSize.bigger),
    ('gazelle', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.grass, AnimalSize.same),
    ('wild_boar', AnimalGroup.wild, AnimalHome.forest, AnimalFood.everything, AnimalSize.bigger),
    ('hedgehog', AnimalGroup.small, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('raccoon', AnimalGroup.wild, AnimalHome.forest, AnimalFood.everything, AnimalSize.smaller),
    ('chimpanzee', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.bigger),
    ('gibbon', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.smaller),
    ('walrus', AnimalGroup.water, AnimalHome.ice, AnimalFood.meat, AnimalSize.bigger),
    ('otter', AnimalGroup.water, AnimalHome.lake, AnimalFood.fish, AnimalSize.smaller),
    ('moose', AnimalGroup.wild, AnimalHome.forest, AnimalFood.plants, AnimalSize.bigger),
    ('skunk', AnimalGroup.wild, AnimalHome.forest, AnimalFood.everything, AnimalSize.smaller),
    ('beaver', AnimalGroup.water, AnimalHome.lake, AnimalFood.plants, AnimalSize.smaller),
    ('porcupine', AnimalGroup.wild, AnimalHome.forest, AnimalFood.plants, AnimalSize.smaller),
    ('armadillo', AnimalGroup.wild, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('opossum', AnimalGroup.small, AnimalHome.forest, AnimalFood.everything, AnimalSize.smaller),
    ('fennec_fox', AnimalGroup.wild, AnimalHome.desert, AnimalFood.everything, AnimalSize.smaller),
    ('magpie', AnimalGroup.birds, AnimalHome.city, AnimalFood.everything, AnimalSize.smaller),
    ('sparrow', AnimalGroup.birds, AnimalHome.city, AnimalFood.seeds, AnimalSize.smaller),
    ('nightingale', AnimalGroup.birds, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('crane', AnimalGroup.birds, AnimalHome.lake, AnimalFood.everything, AnimalSize.same),
    ('hoopoe', AnimalGroup.birds, AnimalHome.meadow, AnimalFood.insects, AnimalSize.smaller),
    ('pheasant', AnimalGroup.birds, AnimalHome.meadow, AnimalFood.seeds, AnimalSize.smaller),
    ('leopard', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.meat, AnimalSize.bigger),
    ('jaguar', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.meat, AnimalSize.bigger),
    ('lynx', AnimalGroup.wild, AnimalHome.forest, AnimalFood.meat, AnimalSize.same),
    ('puma', AnimalGroup.wild, AnimalHome.mountain, AnimalFood.meat, AnimalSize.bigger),
    ('snow_leopard', AnimalGroup.wild, AnimalHome.mountain, AnimalFood.meat, AnimalSize.bigger),
    ('polar_bear', AnimalGroup.wild, AnimalHome.ice, AnimalFood.meat, AnimalSize.bigger),
    ('red_panda', AnimalGroup.wild, AnimalHome.forest, AnimalFood.plants, AnimalSize.smaller),
    ('meerkat', AnimalGroup.wild, AnimalHome.desert, AnimalFood.insects, AnimalSize.smaller),
    ('lemur', AnimalGroup.wild, AnimalHome.forest, AnimalFood.fruit, AnimalSize.smaller),
    ('baboon', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.everything, AnimalSize.same),
    ('mandrill', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.same),
    ('buffalo', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.grass, AnimalSize.bigger),
    ('orangutan', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.bigger),
    ('tapir', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.plants, AnimalSize.bigger),
    ('ibex', AnimalGroup.wild, AnimalHome.mountain, AnimalFood.grass, AnimalSize.bigger),
    ('musk_ox', AnimalGroup.wild, AnimalHome.ice, AnimalFood.grass, AnimalSize.bigger),
    ('chinchilla', AnimalGroup.small, AnimalHome.mountain, AnimalFood.plants, AnimalSize.smaller),
    ('hamster', AnimalGroup.small, AnimalHome.house, AnimalFood.seeds, AnimalSize.smaller),
    ('squirrel_monkey', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.smaller),
    ('capuchin', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.smaller),
    ('japanese_macaque', AnimalGroup.wild, AnimalHome.mountain, AnimalFood.plants, AnimalSize.smaller),
    ('tarsier', AnimalGroup.small, AnimalHome.jungle, AnimalFood.insects, AnimalSize.smaller),
    ('coati', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.everything, AnimalSize.smaller),
    ('african_wild_dog', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.meat, AnimalSize.same),
    ('dingo', AnimalGroup.wild, AnimalHome.desert, AnimalFood.meat, AnimalSize.same),
    ('arctic_fox', AnimalGroup.wild, AnimalHome.ice, AnimalFood.meat, AnimalSize.smaller),
    ('sand_cat', AnimalGroup.wild, AnimalHome.desert, AnimalFood.meat, AnimalSize.smaller),
    ('serval', AnimalGroup.wild, AnimalHome.savanna, AnimalFood.meat, AnimalSize.same),
    ('cockatoo', AnimalGroup.birds, AnimalHome.forest, AnimalFood.seeds, AnimalSize.smaller),
    ('toucan', AnimalGroup.birds, AnimalHome.jungle, AnimalFood.fruit, AnimalSize.smaller),
    ('budgerigar', AnimalGroup.birds, AnimalHome.house, AnimalFood.seeds, AnimalSize.smaller),
    ('starling', AnimalGroup.birds, AnimalHome.city, AnimalFood.insects, AnimalSize.smaller),
    ('chaffinch', AnimalGroup.birds, AnimalHome.forest, AnimalFood.seeds, AnimalSize.smaller),
    ('song_thrush', AnimalGroup.birds, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('nightjar', AnimalGroup.birds, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('pelican', AnimalGroup.birds, AnimalHome.lake, AnimalFood.fish, AnimalSize.bigger),
    ('reindeer', AnimalGroup.wild, AnimalHome.ice, AnimalFood.plants, AnimalSize.bigger),
    ('okapi', AnimalGroup.wild, AnimalHome.jungle, AnimalFood.plants, AnimalSize.bigger),
    ('badger', AnimalGroup.wild, AnimalHome.forest, AnimalFood.everything, AnimalSize.smaller),
    ('ostrich', AnimalGroup.birds, AnimalHome.savanna, AnimalFood.plants, AnimalSize.bigger),
    ('emu', AnimalGroup.birds, AnimalHome.savanna, AnimalFood.everything, AnimalSize.bigger),
    ('kiwi', AnimalGroup.birds, AnimalHome.forest, AnimalFood.insects, AnimalSize.smaller),
    ('guineafowl', AnimalGroup.birds, AnimalHome.savanna, AnimalFood.seeds, AnimalSize.smaller),
    ('quail', AnimalGroup.birds, AnimalHome.meadow, AnimalFood.seeds, AnimalSize.smaller),
    ('partridge', AnimalGroup.birds, AnimalHome.mountain, AnimalFood.seeds, AnimalSize.smaller),
    ('bustard', AnimalGroup.birds, AnimalHome.meadow, AnimalFood.everything, AnimalSize.same),
    ('peregrine_falcon', AnimalGroup.birds, AnimalHome.mountain, AnimalFood.meat, AnimalSize.smaller),
    ('cicada', AnimalGroup.small, AnimalHome.forest, AnimalFood.plants, AnimalSize.smaller),
    ('katydid', AnimalGroup.small, AnimalHome.meadow, AnimalFood.plants, AnimalSize.smaller),
    ('wasp', AnimalGroup.small, AnimalHome.meadow, AnimalFood.everything, AnimalSize.smaller),
    ('stag_beetle', AnimalGroup.small, AnimalHome.forest, AnimalFood.plants, AnimalSize.smaller),
  ]);

  /// The animals that can be listened to.
  static List<Animal> get withSound =>
      [for (final animal in animals) if (animal.hasSound) animal];

  static List<Animal> _build(
    List<(String, AnimalGroup, AnimalHome, AnimalFood, AnimalSize)> rows,
  ) =>
      [
        for (final (index, row) in rows.indexed)
          Animal(
            index: index,
            name: row.$1,
            group: row.$2,
            home: row.$3,
            food: row.$4,
            bigness: row.$5,
          ),
      ];

  /// The animals a small child knows best, as they come first on the page of
  /// all animals. Only what is shown follows this order, never what is saved.
  static const List<String> _familiar = [
    'dog', 'cat', 'cow', 'lion', 'elephant', 'sheep', 'duck', 'horse', //
    'monkey', 'frog', 'rooster', 'pig', 'bear', 'tiger', 'bee', 'rabbit',
    'penguin', 'giraffe', 'chicken', 'goat', 'owl', 'wolf', 'donkey', 'zebra',
    'dolphin', 'mouse', 'snake', 'parrot', 'crocodile', 'fox', 'whale', 'goose',
    'turkey', 'panda', 'camel', 'kangaroo', 'seal', 'koala', 'gorilla',
    'hippopotamus',
  ];

  /// Every animal, the best known ones first and the others as in [animals].
  static final List<Animal> familiarFirst = [
    for (final name in _familiar)
      animals.firstWhere((animal) => animal.name == name),
    for (final animal in animals)
      if (!_familiar.contains(animal.name)) animal,
  ];

  /// Indexes of the animals in [group].
  static Set<int> indexesIn(AnimalGroup group) =>
      {for (final animal in animals) if (animal.group == group) animal.index};

  /// Animals in [group], or all of them when [group] is null.
  static List<Animal> inGroup(AnimalGroup? group) => group == null
      ? animals
      : animals.where((animal) => animal.group == group).toList();
}
