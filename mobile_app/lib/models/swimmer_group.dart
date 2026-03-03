class SwimmerGroup {
  final String id;
  final String name;
  final String? description;
  final List<String> swimmerIds;

  SwimmerGroup({
    required this.id,
    required this.name,
    this.description,
    this.swimmerIds = const [],
  });
}
