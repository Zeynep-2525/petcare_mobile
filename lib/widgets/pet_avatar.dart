import 'dart:io';

import 'package:flutter/material.dart';

import '../models/pet.dart';

class PetAvatar extends StatelessWidget {
  final String? photoPath;
  final String species;
  final double radius;

  const PetAvatar({
    super.key,
    this.photoPath,
    this.species = Pet.speciesOther,
    this.radius = 28,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasValidFile =
        photoPath != null &&
        photoPath!.isNotEmpty &&
        File(photoPath!).existsSync();

    if (hasValidFile) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: colorScheme.surfaceContainerHighest,
        backgroundImage: FileImage(File(photoPath!)),
      );
    }

    final (backgroundColor, foregroundColor, icon) = _resolveFallbackStyle(
      colorScheme,
    );

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      child: Icon(icon, size: radius * 1.05, color: foregroundColor),
    );
  }

  (Color, Color, IconData) _resolveFallbackStyle(ColorScheme colorScheme) {
    switch (species) {
      case Pet.speciesCat:
        return (
          colorScheme.primaryContainer,
          colorScheme.onPrimaryContainer,
          Icons.pets,
        );
      case Pet.speciesDog:
        return (
          colorScheme.secondaryContainer,
          colorScheme.onSecondaryContainer,
          Icons.pets,
        );
      default:
        return (
          colorScheme.tertiaryContainer,
          colorScheme.onTertiaryContainer,
          Icons.cruelty_free,
        );
    }
  }
}
