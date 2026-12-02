import 'battle_items.dart';

/// Un lugar del equipo: el Pokémon y el objeto que lleva.
class TeamMember {
  const TeamMember({required this.pokemonId, this.heldItem});

  final int pokemonId;
  final HeldItem? heldItem;

  static const maxSize = 6;

  TeamMember withItem(HeldItem? item) =>
      TeamMember(pokemonId: pokemonId, heldItem: item);

  @override
  bool operator ==(Object other) =>
      other is TeamMember &&
      other.pokemonId == pokemonId &&
      other.heldItem == heldItem;

  @override
  int get hashCode => Object.hash(pokemonId, heldItem);
}
