import 'package:flutter/material.dart';

enum MascotSlot {
  hat,
  cape,
  weapon,
  accessory,
}

class MascotCosmeticItem {
  final String id;
  final MascotSlot slot;
  final String name;
  final String description;
  final int gemPrice;
  final Color primaryColor;
  final Color secondaryColor;
  final String rarity;
  final IconData icon;

  const MascotCosmeticItem({
    required this.id,
    required this.slot,
    required this.name,
    required this.description,
    required this.gemPrice,
    required this.primaryColor,
    required this.secondaryColor,
    this.rarity = 'Classic',
    required this.icon,
  });
}

/// Immutable equipped outfit configuration rendered live inside [Quixote2DPainter]
/// across all 7 animation clips and all 7 expressions.
class QuixoteWardrobe {
  final String hatId;
  final String capeId;
  final String weaponId;
  final String accessoryId;

  const QuixoteWardrobe({
    this.hatId = 'hat_adventurer',
    this.capeId = 'cape_crimson',
    this.weaponId = 'prop_walnut',
    this.accessoryId = 'acc_none',
  });

  static const QuixoteWardrobe classic = QuixoteWardrobe();

  QuixoteWardrobe copyWith({
    String? hatId,
    String? capeId,
    String? weaponId,
    String? accessoryId,
  }) {
    return QuixoteWardrobe(
      hatId: hatId ?? this.hatId,
      capeId: capeId ?? this.capeId,
      weaponId: weaponId ?? this.weaponId,
      accessoryId: accessoryId ?? this.accessoryId,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuixoteWardrobe &&
          hatId == other.hatId &&
          capeId == other.capeId &&
          weaponId == other.weaponId &&
          accessoryId == other.accessoryId;

  @override
  int get hashCode => Object.hash(hatId, capeId, weaponId, accessoryId);
}

class MascotWardrobeCatalog {
  static const List<MascotCosmeticItem> allItems = [
    // ---------------- HATS & HELMS ----------------
    MascotCosmeticItem(
      id: 'hat_adventurer',
      slot: MascotSlot.hat,
      name: 'Adventurer Hat',
      description: 'Don Quixote\'s iconic wide-brimmed tan traveler hat with gold clasp.',
      gemPrice: 0,
      primaryColor: Color(0xFFC89B6E),
      secondaryColor: Color(0xFF7D3C2C),
      rarity: 'Classic',
      icon: Icons.explore_rounded,
    ),
    MascotCosmeticItem(
      id: 'hat_mambrino',
      slot: MascotSlot.hat,
      name: 'Mambrino\'s Gold Helm',
      description: 'The legendary gleaming golden helmet of La Mancha crowned with a crimson plume.',
      gemPrice: 350,
      primaryColor: Color(0xFFF5B727),
      secondaryColor: Color(0xFFD93B2E),
      rarity: 'Epic',
      icon: Icons.shield_rounded,
    ),
    MascotCosmeticItem(
      id: 'hat_beret',
      slot: MascotSlot.hat,
      name: 'Velvet Poet Beret',
      description: 'Jaunty crimson velvet scholar\'s beret accented with a golden quill plume.',
      gemPrice: 250,
      primaryColor: Color(0xFFB52B49),
      secondaryColor: Color(0xFFFFCA3A),
      rarity: 'Rare',
      icon: Icons.history_edu_rounded,
    ),
    MascotCosmeticItem(
      id: 'hat_wizard',
      slot: MascotSlot.hat,
      name: 'Starlight Archivist Hat',
      description: 'Midnight indigo scholar\'s pointed hat dusted with golden constellations.',
      gemPrice: 450,
      primaryColor: Color(0xFF343A9E),
      secondaryColor: Color(0xFFFFD166),
      rarity: 'Epic',
      icon: Icons.auto_awesome_rounded,
    ),
    MascotCosmeticItem(
      id: 'hat_crown',
      slot: MascotSlot.hat,
      name: 'Sovereign Laurel Crown',
      description: 'Royal gold circlet studded with emerald & ruby jewels for master readers.',
      gemPrice: 600,
      primaryColor: Color(0xFFFFC800),
      secondaryColor: Color(0xFF58CC02),
      rarity: 'Legendary',
      icon: Icons.workspace_premium_rounded,
    ),

    // ---------------- FLUID CAPES ----------------
    MascotCosmeticItem(
      id: 'cape_crimson',
      slot: MascotSlot.cape,
      name: 'Crimson Knight Cape',
      description: 'Classic billowing crimson cloth cape with golden collar pin.',
      gemPrice: 0,
      primaryColor: Color(0xFFE64638),
      secondaryColor: Color(0xFFB02A22),
      rarity: 'Classic',
      icon: Icons.flag_rounded,
    ),
    MascotCosmeticItem(
      id: 'cape_emerald',
      slot: MascotSlot.cape,
      name: 'Emerald Grove Cape',
      description: 'Vibrant woodland green fluid cape trimmed in gleaming sunlit gold.',
      gemPrice: 250,
      primaryColor: Color(0xFF2EC24B),
      secondaryColor: Color(0xFF198733),
      rarity: 'Rare',
      icon: Icons.forest_rounded,
    ),
    MascotCosmeticItem(
      id: 'cape_starlight',
      slot: MascotSlot.cape,
      name: 'Starlight Nebula Cape',
      description: 'Deep astral indigo cape dotted with sparkling golden star flecks.',
      gemPrice: 450,
      primaryColor: Color(0xFF3E3AA8),
      secondaryColor: Color(0xFF211E66),
      rarity: 'Epic',
      icon: Icons.nights_stay_rounded,
    ),
    MascotCosmeticItem(
      id: 'cape_obsidian',
      slot: MascotSlot.cape,
      name: 'Shadow Ember Mantle',
      description: 'Matte obsidian knight cloak with a glowing amber-gold inner lining.',
      gemPrice: 400,
      primaryColor: Color(0xFF252A36),
      secondaryColor: Color(0xFFFF7A18),
      rarity: 'Epic',
      icon: Icons.local_fire_department_rounded,
    ),
    MascotCosmeticItem(
      id: 'cape_royal_gold',
      slot: MascotSlot.cape,
      name: 'Sovereign Royal Mantle',
      description: 'Ceremonial royal sapphire cape edged with bold gold heraldic trim.',
      gemPrice: 550,
      primaryColor: Color(0xFF1D4ED8),
      secondaryColor: Color(0xFFFFC800),
      rarity: 'Legendary',
      icon: Icons.military_tech_rounded,
    ),

    // ---------------- WEAPONS & TOMES ----------------
    MascotCosmeticItem(
      id: 'prop_walnut',
      slot: MascotSlot.weapon,
      name: 'Walnut Spear & Tome',
      description: 'Trusted walnut lance and embossed leather Windmill chronicle.',
      gemPrice: 0,
      primaryColor: Color(0xFF8F5B37),
      secondaryColor: Color(0xFFC8D5E6),
      rarity: 'Classic',
      icon: Icons.menu_book_rounded,
    ),
    MascotCosmeticItem(
      id: 'prop_crystal',
      slot: MascotSlot.weapon,
      name: 'Crystal Lance & Azure Tome',
      description: 'Glacial crystal spearhead paired with a sapphire-bound grimoire.',
      gemPrice: 380,
      primaryColor: Color(0xFF1CB0F6),
      secondaryColor: Color(0xFF1E3A8A),
      rarity: 'Epic',
      icon: Icons.diamond_rounded,
    ),
    MascotCosmeticItem(
      id: 'prop_torch',
      slot: MascotSlot.weapon,
      name: 'Campfire Torch & Ember Tome',
      description: 'Live flickering beacon torch lance and warm hearth-leather book.',
      gemPrice: 520,
      primaryColor: Color(0xFFFF9600),
      secondaryColor: Color(0xFFDC2626),
      rarity: 'Legendary',
      icon: Icons.whatshot_rounded,
    ),
    MascotCosmeticItem(
      id: 'prop_gilded',
      slot: MascotSlot.weapon,
      name: 'Gilded Halberd & Royal Tome',
      description: 'Polished golden champion spearhead and ivory-gilded masterwork.',
      gemPrice: 650,
      primaryColor: Color(0xFFFFC800),
      secondaryColor: Color(0xFFFDF8EB),
      rarity: 'Legendary',
      icon: Icons.auto_stories_rounded,
    ),

    // ---------------- ACCESSORIES ----------------
    MascotCosmeticItem(
      id: 'acc_none',
      slot: MascotSlot.accessory,
      name: 'No Eyewear',
      description: 'Unadorned chivalric gaze ready for distant windmills.',
      gemPrice: 0,
      primaryColor: Color(0xFF94A3B8),
      secondaryColor: Color(0xFF64748B),
      rarity: 'Classic',
      icon: Icons.visibility_rounded,
    ),
    MascotCosmeticItem(
      id: 'acc_monocle',
      slot: MascotSlot.accessory,
      name: 'Scholar\'s Gold Monocle',
      description: 'Crisp gold-rimmed monocle with diagonal gleam and delicate chain.',
      gemPrice: 220,
      primaryColor: Color(0xFFFFC800),
      secondaryColor: Color(0xFFBAE6FD),
      rarity: 'Rare',
      icon: Icons.search_rounded,
    ),
    MascotCosmeticItem(
      id: 'acc_glasses',
      slot: MascotSlot.accessory,
      name: 'Archivist Spectacles',
      description: 'Charming round golden reading glasses built for late-night chapters.',
      gemPrice: 280,
      primaryColor: Color(0xFFF59E0B),
      secondaryColor: Color(0xFFE0F2FE),
      rarity: 'Rare',
      icon: Icons.menu_book_outlined,
    ),
    MascotCosmeticItem(
      id: 'acc_halo',
      slot: MascotSlot.accessory,
      name: 'Laurel Glory Halo',
      description: 'Luminous golden halo ring gently floating above Don Quixote\'s hat.',
      gemPrice: 580,
      primaryColor: Color(0xFFFFD84D),
      secondaryColor: Color(0xFFFFF3B0),
      rarity: 'Legendary',
      icon: Icons.wb_sunny_rounded,
    ),
  ];

  static List<MascotCosmeticItem> itemsForSlot(MascotSlot slot) =>
      allItems.where((i) => i.slot == slot).toList();

  static MascotCosmeticItem byId(String id) => allItems.firstWhere(
        (i) => i.id == id,
        orElse: () => allItems.first,
      );

  static String slotLabel(MascotSlot slot) {
    switch (slot) {
      case MascotSlot.hat:
        return 'Hats & Helms';
      case MascotSlot.cape:
        return 'Fluid Capes';
      case MascotSlot.weapon:
        return 'Lance & Tome';
      case MascotSlot.accessory:
        return 'Accessories';
    }
  }

  static IconData slotIcon(MascotSlot slot) {
    switch (slot) {
      case MascotSlot.hat:
        return Icons.workspace_premium_rounded;
      case MascotSlot.cape:
        return Icons.checkroom_rounded;
      case MascotSlot.weapon:
        return Icons.auto_stories_rounded;
      case MascotSlot.accessory:
        return Icons.auto_awesome_rounded;
    }
  }
}
