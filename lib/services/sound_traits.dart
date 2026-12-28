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
  'badger',
  'beaver',
  'stag_beetle',
};

/// Animals a child cannot tell apart by ear. An animal may be in more than
/// one group; two animals sound alike when any group holds both.
const List<Set<String>> soundAlikeGroups = [
  {'bee', 'wasp', 'ladybug', 'stag_beetle', 'dragonfly', 'butterfly'},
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
  {'cat', 'lynx', 'serval', 'sand_cat', 'snow_leopard', 'puma'},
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
  {'cow', 'buffalo', 'bison', 'musk_ox'},
  {'pig', 'wild_boar', 'reindeer'},
  {'dog', 'wild_boar'},
  {'frog', 'poison_dart_frog'},
  {'owl', 'ostrich', 'hoopoe'},
  {'llama', 'alpaca'},
  {'duck', 'goose', 'swan'},
  {'duck', 'gazelle'},
  {'chicken', 'rooster', 'partridge', 'guineafowl', 'pheasant', 'quail'},
  {'horse', 'donkey', 'zebra'},
  {'dog', 'zebra'},
  {'bear', 'polar_bear', 'panda'},
  {'mouse', 'hamster', 'chinchilla', 'squirrel'},
  {'crow', 'magpie'},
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
];

/// Whether [a] and [b] sound alike, so that a game must not offer one as a
/// wrong answer for the other.
bool soundAlike(String a, String b) =>
    a == b ||
    soundAlikeGroups.any((group) => group.contains(a) && group.contains(b));
