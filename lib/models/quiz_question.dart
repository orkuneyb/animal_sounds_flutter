class QuizQuestion {
  final int id;
  final String question;
  final String correctAnswer;
  final List<String> options;
  final String? imagePath;
  final String? soundPath;
  String? userAnswer;

  QuizQuestion({
    required this.id,
    required this.question,
    required this.correctAnswer,
    required List<String> options,
    this.imagePath,
    this.soundPath,
    this.userAnswer,
  }) : options = List.unmodifiable(options);

  /// Whether the sound is what the question is about; with a picture it only
  /// belongs to the animal shown.
  bool get asksSound => soundPath != null && imagePath == null;

  int get correctOptionIndex => options.indexOf(correctAnswer);
}
