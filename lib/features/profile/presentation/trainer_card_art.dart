import 'package:flutter/material.dart';

/// Pixeles de estrellas y medallas: `o` contorno, `f` relleno, `w` brillo.

const starRows = [
  '...o...',
  '..ofo..',
  'oofffoo',
  'offwffo',
  '.offfo.',
  'offoffo',
  'oo...oo',
];

const medalShapes = [
  [
    '..oooo..',
    '.offffo.',
    'offwfffo',
    'ofwffffo',
    'offffffo',
    'offffffo',
    '.offffo.',
    '..oooo..',
  ],
  [
    '...oo...',
    '..offo..',
    '.ofwffo.',
    '.offffo.',
    'ofwffffo',
    'offffffo',
    '.offffo.',
    '..oooo..',
  ],
  [
    '...oo...',
    '..offo..',
    'ooffffoo',
    'offwfffo',
    '.offffo.',
    '.offffo.',
    'ofo..ofo',
    'oo....oo',
  ],
];

const medalColors = <(Color, Color)>[
  (Color(0xFF3C3C46), Color(0xFFA8A8B4)),
  (Color(0xFF1C3C7A), Color(0xFF4FA3E8)),
  (Color(0xFF7A4A10), Color(0xFFF6A623)),
  (Color(0xFF14502C), Color(0xFF4FC17F)),
  (Color(0xFF4A2670), Color(0xFFB667CF)),
  (Color(0xFF7A1C28), Color(0xFFE5575F)),
  (Color(0xFF16595C), Color(0xFF3FC6BE)),
  (Color(0xFF7A5A10), Color(0xFFFFD84A)),
];
