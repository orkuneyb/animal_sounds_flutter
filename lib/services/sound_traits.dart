/// What the sound games need to know about how the animals sound.
///
/// Names are the English keys of [AnimalRepository].
library;

/// Animals whose sound cannot be guessed by ear: they hardly have a voice, so
/// what is heard is how they move, dig, chew or swim.
///
/// The sound is right for the animal and is played everywhere else. Guess the
/// Sound only never asks for it; the animal may still be a wrong picture.
const Set<String> notGuessable = {
  'sea_turtle',
  'clownfish',
  'shark',
  'starfish',
  'seahorse',
  'salamander',
  'tortoise',
  'ladybug',
  'ant',
  'centipede',
  'butterfly',
  'dragonfly',
  'badger',
  'beaver',
  'stag_beetle',
  'chameleon',
  'iguana',
  'bearded_dragon',
  'tarantula',
  'praying_mantis',
  'rhinoceros_beetle',
  'rabbit', // It nibbles, as many others do.
};

/// Animals whose sound is not a voice but how they move or eat, or what is
/// around them. The animal page says so under the name; everything else
/// treats them like any other animal.
const Set<String> movementSounds = {
  'sea_turtle',
  'shark',
  'starfish',
  'salamander',
  'tortoise',
  'ladybug',
  'ant',
  'centipede',
  'butterfly',
  'dragonfly',
  'beaver',
  'stag_beetle',
  'chameleon',
  'iguana',
  'rabbit',
  'bearded_dragon',
  'praying_mantis',
};

/// Animals a child cannot tell apart by ear. An animal may be in more than
/// one group; two animals sound alike when any group holds both.
const List<Set<String>> soundAlikeGroups = [
  {
    'bee',
    'wasp',
    'ladybug',
    'stag_beetle',
    'dragonfly',
    'butterfly',
    'chameleon', // It catches a fly.
  },
  {'cricket', 'katydid', 'cicada', 'grasshopper', 'poison_dart_frog'},
  {
    'snake',
    'chameleon',
    'iguana',
    'bearded_dragon',
    'tarantula',
    'praying_mantis',
    'rhinoceros_beetle',
  },
  {'lion', 'tiger', 'leopard', 'jaguar', 'puma', 'snow_leopard', 'cheetah'},
  {'lion', 'jaguar', 'walrus'},
  {'lion', 'polar_bear'},
  // Growls from deep in the throat; the cheetah purrs.
  {
    'tiger',
    'leopard',
    'jaguar',
    'cheetah',
    'crocodile',
    'bear',
    'polar_bear',
    'orangutan',
    'badger',
  },
  {'cat', 'cheetah'},
  {'cat', 'lynx', 'serval', 'sand_cat', 'snow_leopard', 'puma'},
  {'cat', 'otter'},
  {
    'dog',
    'wolf',
    'dingo',
    'fox',
    'arctic_fox',
    'fennec_fox',
    'african_wild_dog',
  },
  {'sheep', 'goat', 'ibex'},
  {'cow', 'buffalo', 'bison', 'musk_ox', 'llama', 'walrus'},
  {'pig', 'wild_boar', 'reindeer', 'porcupine', 'okapi', 'giraffe'},
  {'giraffe', 'polar_bear'},
  {'reindeer', 'ostrich', 'hippopotamus', 'kangaroo'},
  {'frog', 'poison_dart_frog'},
  {'owl', 'ostrich', 'hoopoe'},
  {'owl', 'gibbon'},
  {'owl', 'monkey', 'mandrill'},
  {'llama', 'alpaca'},
  {'duck', 'goose', 'swan'},
  {'duck', 'gazelle'},
  {
    'chicken',
    'rooster',
    'partridge',
    'guineafowl',
    'pheasant',
    'quail',
    'peacock',
  },
  {'turkey', 'partridge', 'raccoon'},
  {'horse', 'donkey', 'zebra'},
  {'dog', 'zebra'},
  {'mandrill', 'zebra'},
  {'bear', 'polar_bear', 'panda'},
  {'bear', 'polar_bear', 'walrus'},
  {'mouse', 'hamster', 'chinchilla', 'squirrel', 'tarsier'},
  // One fast trill.
  {
    'squirrel',
    'cricket',
    'grasshopper',
    'katydid',
    'nightjar',
    'praying_mantis',
  },
  {'crow', 'magpie'},
  {'crow', 'bustard', 'monkey'},
  {'jaguar', 'bustard'}, // Short hoarse bursts, one after the other.
  {'stork', 'pelican'},
  {
    'canary',
    'budgerigar',
    'sparrow',
    'chaffinch',
    'nightingale',
    'song_thrush',
    'starling',
  },
  {'parrot', 'cockatoo'},
  {'gorilla', 'chimpanzee', 'orangutan', 'baboon', 'mandrill'},
  {'monkey', 'chimpanzee', 'mandrill', 'baboon'},
  {'monkey', 'arctic_fox'},
  {'hyena', 'chimpanzee'},
  {
    'monkey',
    'capuchin',
    'squirrel_monkey',
    'japanese_macaque',
    'lemur',
    'tarsier',
    'gibbon',
  },
  {'seal', 'walrus'},
  {'deer', 'reindeer', 'moose'},
  {'emu', 'ostrich'},
  {'seagull', 'eagle', 'peregrine_falcon'},
  {'eagle', 'otter'},
];

/// Whether [a] and [b] sound alike, so that a game must not offer one as a
/// wrong answer for the other.
bool soundAlike(String a, String b) =>
    a == b ||
    soundAlikeGroups.any((group) => group.contains(a) && group.contains(b));
