import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  List<(String, String)> imports(String folderPattern) {
    final result = <(String, String)>[];
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      final path = file.path.replaceAll(r'\', '/');
      if (!path.endsWith('.dart') || !path.contains(folderPattern)) continue;
      for (final line in file.readAsLinesSync()) {
        if (line.startsWith('import ')) result.add((path, line));
      }
    }
    return result;
  }

  test('el dominio no depende de frameworks ni de otras capas', () {
    final forbidden = RegExp(
      r'package:(flutter|drift|graphql|http|connectivity_plus)|/data/|/presentation/|core/database',
    );
    final violations = [
      for (final (path, line) in imports('/domain/'))
        if (forbidden.hasMatch(line)) '$path -> $line',
    ];
    expect(violations, isEmpty);
  });

  test('la presentación no importa la capa de datos ni la base', () {
    final forbidden = RegExp(
      r'/data/|core/database|package:drift|package:graphql',
    );
    final violations = [
      for (final (path, line) in imports('/presentation/'))
        if (forbidden.hasMatch(line)) '$path -> $line',
    ];
    expect(violations, isEmpty);
  });
}
