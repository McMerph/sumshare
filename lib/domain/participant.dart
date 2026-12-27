class Participant {
  const Participant({
    required this.id,
    required this.name,
    this.startingBalance = 0,
  });

  final int id;
  final String name;
  final int startingBalance;

  Participant copyWith({String? name, int? startingBalance}) => Participant(
    id: id,
    name: name ?? this.name,
    startingBalance: startingBalance ?? this.startingBalance,
  );
}
