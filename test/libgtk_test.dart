import 'dart:ffi' as ffi;

import 'package:flutter_test/flutter_test.dart';
import 'package:gtk/src/gtk_icon_lookup.dart';
import 'package:gtk/src/libgtk.dart';

ffi.Pointer<T> _unusedLookup<T extends ffi.NativeType>(String symbolName) {
  throw StateError('Unexpected lookup of $symbolName');
}

GtkProcessBindings _bindingsFor(Set<String> symbols) {
  return GtkProcessBindings.fromLookup(
    lookup: _unusedLookup,
    providesSymbol: symbols.contains,
  );
}

void main() {
  test('selects GTK 3 from process symbols', () {
    final GtkProcessBindings bindings = _bindingsFor({'gtk_icon_theme_get_default'});

    expect(bindings.version, GtkMajorVersion.gtk3);
    expect(bindings.iconLookup, isA<Gtk3IconLookup>());
  });

  test('selects GTK 4 from process symbols', () {
    final GtkProcessBindings bindings = _bindingsFor({'gtk_icon_theme_get_for_display'});

    expect(bindings.version, GtkMajorVersion.gtk4);
    expect(bindings.iconLookup, isA<Gtk4IconLookup>());
  });

  test('rejects a process exposing both GTK versions', () {
    expect(
      () => _bindingsFor({
        'gtk_icon_theme_get_default',
        'gtk_icon_theme_get_for_display',
      }),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('both GTK 3 and GTK 4'),
        ),
      ),
    );
  });

  test('rejects a process exposing neither GTK version', () {
    expect(
      () => _bindingsFor({}),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          contains('neither GTK 3 nor GTK 4'),
        ),
      ),
    );
  });
}
