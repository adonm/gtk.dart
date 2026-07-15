import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtk/src/gtk_icon_lookup.dart';

void main() {
  test('looks up a GTK 4 icon and releases all owned values', () {
    using((arena) {
      final bindings = _FakeGtk4IconBindings()
        ..path = '/usr/share/icons/TestTheme/folder.svg'.toNativeUtf8(allocator: arena).cast();

      final String? result = Gtk4IconLookup(bindings).findIcon(
        'folder',
        size: 32,
        scale: 2,
      );

      expect(result, '/usr/share/icons/TestTheme/folder.svg');
      expect(bindings.defaultDisplayCalls, 1);
      expect(bindings.defaultThemeCalls, 1);
      expect(bindings.newThemeCalls, 0);
      expect(bindings.lookedUpName, 'folder');
      expect(bindings.lookupFallbacks, ffi.nullptr);
      expect(bindings.lookupSize, 32);
      expect(bindings.lookupScale, 2);
      expect(bindings.lookupDirection, 0);
      expect(bindings.lookupFlags, 0);
      expect(bindings.freed, [bindings.path.cast()]);
      expect(
        bindings.unreferenced,
        [bindings.file.cast(), bindings.paintable.cast()],
      );
    });
  });

  test('sets and releases a custom GTK 4 theme', () {
    using((arena) {
      final bindings = _FakeGtk4IconBindings()
        ..path = '/usr/share/icons/MyTheme/folder.svg'.toNativeUtf8(allocator: arena).cast();

      final String? result = Gtk4IconLookup(bindings).findIcon(
        'folder',
        size: 48,
        scale: 1,
        themeName: 'MyTheme',
      );

      expect(result, '/usr/share/icons/MyTheme/folder.svg');
      expect(bindings.defaultDisplayCalls, 0);
      expect(bindings.defaultThemeCalls, 0);
      expect(bindings.newThemeCalls, 1);
      expect(bindings.setThemeName, 'MyTheme');
      expect(
        bindings.unreferenced,
        [
          bindings.file.cast(),
          bindings.paintable.cast(),
          bindings.customTheme.cast(),
        ],
      );
    });
  });

  test('returns null for a missing GTK 4 icon without looking it up', () {
    final bindings = _FakeGtk4IconBindings()..hasIcon = false;

    final String? result = Gtk4IconLookup(bindings).findIcon(
      'missing',
      size: 48,
      scale: 1,
      themeName: 'MyTheme',
    );

    expect(result, isNull);
    expect(bindings.lookupCalls, 0);
    expect(bindings.unreferenced, [bindings.customTheme.cast()]);
  });

  test('releases GTK 4 objects when an icon has no local path', () {
    final bindings = _FakeGtk4IconBindings();

    final String? result = Gtk4IconLookup(bindings).findIcon(
      'folder',
      size: 48,
      scale: 1,
    );

    expect(result, isNull);
    expect(bindings.freed, isEmpty);
    expect(
      bindings.unreferenced,
      [bindings.file.cast(), bindings.paintable.cast()],
    );
  });
}

class _FakeGtk4IconBindings implements Gtk4IconBindings {
  final display = ffi.Pointer<GdkDisplay>.fromAddress(0x1000);
  final defaultTheme = ffi.Pointer<Gtk4IconTheme>.fromAddress(0x2000);
  final customTheme = ffi.Pointer<Gtk4IconTheme>.fromAddress(0x3000);
  final paintable = ffi.Pointer<GtkIconPaintable>.fromAddress(0x4000);
  final file = ffi.Pointer<GFile>.fromAddress(0x5000);

  ffi.Pointer<ffi.Char> path = ffi.nullptr;
  bool hasIcon = true;
  int defaultDisplayCalls = 0;
  int defaultThemeCalls = 0;
  int newThemeCalls = 0;
  int lookupCalls = 0;
  String? setThemeName;
  String? lookedUpName;
  ffi.Pointer<ffi.Pointer<ffi.Char>>? lookupFallbacks;
  int? lookupSize;
  int? lookupScale;
  int? lookupDirection;
  int? lookupFlags;
  final freed = <ffi.Pointer<ffi.Void>>[];
  final unreferenced = <ffi.Pointer<ffi.Void>>[];

  @override
  ffi.Pointer<GdkDisplay> gdkDisplayGetDefault() {
    defaultDisplayCalls++;
    return display;
  }

  @override
  ffi.Pointer<Gtk4IconTheme> gtkIconThemeGetForDisplay(
    ffi.Pointer<GdkDisplay> display,
  ) {
    expect(display, this.display);
    defaultThemeCalls++;
    return defaultTheme;
  }

  @override
  ffi.Pointer<Gtk4IconTheme> gtkIconThemeNew() {
    newThemeCalls++;
    return customTheme;
  }

  @override
  void gtkIconThemeSetThemeName(
    ffi.Pointer<Gtk4IconTheme> theme,
    ffi.Pointer<ffi.Char> name,
  ) {
    expect(theme, customTheme);
    setThemeName = name.cast<Utf8>().toDartString();
  }

  @override
  int gtkIconThemeHasIcon(
    ffi.Pointer<Gtk4IconTheme> theme,
    ffi.Pointer<ffi.Char> name,
  ) {
    lookedUpName = name.cast<Utf8>().toDartString();
    return hasIcon ? 1 : 0;
  }

  @override
  ffi.Pointer<GtkIconPaintable> gtkIconThemeLookupIcon(
    ffi.Pointer<Gtk4IconTheme> theme,
    ffi.Pointer<ffi.Char> name,
    ffi.Pointer<ffi.Pointer<ffi.Char>> fallbacks,
    int size,
    int scale,
    int direction,
    int flags,
  ) {
    lookupCalls++;
    lookupFallbacks = fallbacks;
    lookupSize = size;
    lookupScale = scale;
    lookupDirection = direction;
    lookupFlags = flags;
    return paintable;
  }

  @override
  ffi.Pointer<GFile> gtkIconPaintableGetFile(
    ffi.Pointer<GtkIconPaintable> paintable,
  ) {
    expect(paintable, this.paintable);
    return file;
  }

  @override
  ffi.Pointer<ffi.Char> gFileGetPath(ffi.Pointer<GFile> file) {
    expect(file, this.file);
    return path;
  }

  @override
  void gFree(ffi.Pointer<ffi.Void> memory) {
    freed.add(memory);
  }

  @override
  void gObjectUnref(ffi.Pointer<ffi.Void> object) {
    unreferenced.add(object);
  }
}
