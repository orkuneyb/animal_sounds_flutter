/// Our other apps for children, as the promo card shows them. Only apps that
/// are made for children may stand here.
enum PromotedApp {
  animalMatch('animal_match', 'com.devork.animalmatch', isActive: true),

  // To switch on as soon as its store page is open.
  vehicleSounds('vehicle_sounds', 'com.devork.vehiclesounds', isActive: false);

  const PromotedApp(this.id, this.package, {required this.isActive});

  /// The name in saved data and events. The texts are `<id>_name` and
  /// `<id>_desc`.
  final String id;

  /// The id of the store page.
  final String package;

  final bool isActive;

  static List<PromotedApp> get active =>
      [for (final app in values) if (app.isActive) app];
}
