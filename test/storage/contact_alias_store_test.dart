import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meshcore_open/models/contact.dart';
import 'package:meshcore_open/storage/contact_alias_store.dart';
import 'package:meshcore_open/storage/prefs_manager.dart';
import 'package:meshcore_open/utils/contact_search.dart';
import 'package:shared_preferences/shared_preferences.dart';

Contact _contact(int seed, String name) => Contact(
  publicKey: Uint8List.fromList(List.generate(32, (i) => (seed + i) & 0xff)),
  name: name,
  type: 1,
  pathLength: -1,
  path: Uint8List(0),
  lastSeen: DateTime(2026),
);

void main() {
  const radioA =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const radioB =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    PrefsManager.reset();
    await PrefsManager.initialize();
    ContactAliasStore.scopeKeyHex = radioA;
  });

  test('custom name replaces the shown name, not the advertised one', () async {
    final green = _contact(1, 'GREEN');
    expect(green.displayName, 'GREEN');
    expect(green.customName, isNull);

    await ContactAliasStore.setAlias(green.publicKeyHex, '  Сашко  ');
    expect(green.displayName, 'Сашко');
    expect(green.name, 'GREEN');
    expect(
      PrefsManager.instance.getString('contact_alias_aaaaaaaaaa'),
      isNotNull,
    );
  });

  test('blank alias clears it and removes the key when empty', () async {
    final green = _contact(1, 'GREEN');
    await ContactAliasStore.setAlias(green.publicKeyHex, 'Сашко');
    await ContactAliasStore.setAlias(green.publicKeyHex, '   ');
    expect(green.displayName, 'GREEN');
    expect(PrefsManager.instance.getString('contact_alias_aaaaaaaaaa'), isNull);
  });

  test('alias is capped at 31 characters', () async {
    final green = _contact(1, 'GREEN');
    await ContactAliasStore.setAlias(green.publicKeyHex, 'x' * 40);
    expect(green.displayName.length, ContactAliasStore.maxLength);
  });

  test('aliases are scoped to the connected radio', () async {
    final green = _contact(1, 'GREEN');
    await ContactAliasStore.setAlias(green.publicKeyHex, 'Сашко');
    ContactAliasStore.scopeKeyHex = radioB;
    expect(green.displayName, 'GREEN');
    ContactAliasStore.scopeKeyHex = radioA;
    expect(green.displayName, 'Сашко');
  });

  test('a restored preference is picked up without rebinding', () async {
    final green = _contact(1, 'GREEN');
    expect(green.displayName, 'GREEN');
    await PrefsManager.instance.setString(
      'contact_alias_aaaaaaaaaa',
      '{"${green.publicKeyHex}":"Сашко"}',
    );
    expect(green.displayName, 'Сашко');
  });

  test('search finds a contact by custom or advertised name', () async {
    final green = _contact(1, 'GREEN');
    await ContactAliasStore.setAlias(green.publicKeyHex, 'Сашко');
    expect(matchesContactQuery(green, 'Саш'), isTrue);
    expect(matchesContactQuery(green, 'gree'), isTrue);
  });
}
