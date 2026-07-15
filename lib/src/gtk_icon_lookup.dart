import 'dart:ffi' as ffi;

import 'package:ffi/ffi.dart' as ffi;

import 'libgtk.g.dart';

typedef NativeSymbolLookup = ffi.Pointer<T> Function<T extends ffi.NativeType>(
  String symbolName,
);

abstract class GtkIconLookup {
  String? findIcon(
    String name, {
    required int size,
    required int scale,
    String? themeName,
  });
}

class Gtk3IconLookup implements GtkIconLookup {
  Gtk3IconLookup(this._lib);

  final LibGtk _lib;

  @override
  String? findIcon(
    String name, {
    required int size,
    required int scale,
    String? themeName,
  }) {
    return ffi.using((arena) {
      final ffi.Pointer<GtkIconTheme> theme =
          themeName == null ? _lib.gtk_icon_theme_get_default() : _createTheme(themeName, arena);

      try {
        final ffi.Pointer<ffi.Char> iconName = name.toNativeUtf8(allocator: arena).cast<ffi.Char>();
        final ffi.Pointer<GtkIconInfo> iconInfo = _lib.gtk_icon_theme_lookup_icon_for_scale(
          theme,
          iconName,
          size,
          scale,
          GtkIconLookupFlags.GTK_ICON_LOOKUP_FORCE_SIZE,
        );
        if (iconInfo == ffi.nullptr) {
          return null;
        }

        try {
          final ffi.Pointer<ffi.Char> filename = _lib.gtk_icon_info_get_filename(iconInfo);
          return filename == ffi.nullptr ? null : filename.cast<ffi.Utf8>().toDartString();
        } finally {
          _lib.gtk_icon_info_free(iconInfo);
        }
      } finally {
        if (themeName != null) {
          _lib.g_object_unref(theme.cast());
        }
      }
    });
  }

  ffi.Pointer<GtkIconTheme> _createTheme(String name, ffi.Arena arena) {
    final ffi.Pointer<GtkIconTheme> theme = _lib.gtk_icon_theme_new();
    final ffi.Pointer<ffi.Char> nativeName = name.toNativeUtf8(allocator: arena).cast<ffi.Char>();
    _lib.gtk_icon_theme_set_custom_theme(theme, nativeName);
    return theme;
  }
}

final class GdkDisplay extends ffi.Opaque {}

final class Gtk4IconTheme extends ffi.Opaque {}

final class GtkIconPaintable extends ffi.Opaque {}

final class GFile extends ffi.Opaque {}

const _gtkTextDirectionNone = 0;
const _gtkIconLookupFlagsNone = 0;

abstract class Gtk4IconBindings {
  factory Gtk4IconBindings.fromLookup(NativeSymbolLookup lookup) = _DynamicGtk4IconBindings;

  ffi.Pointer<GdkDisplay> gdkDisplayGetDefault();
  ffi.Pointer<Gtk4IconTheme> gtkIconThemeGetForDisplay(
    ffi.Pointer<GdkDisplay> display,
  );
  ffi.Pointer<Gtk4IconTheme> gtkIconThemeNew();
  void gtkIconThemeSetThemeName(
    ffi.Pointer<Gtk4IconTheme> theme,
    ffi.Pointer<ffi.Char> name,
  );
  int gtkIconThemeHasIcon(
    ffi.Pointer<Gtk4IconTheme> theme,
    ffi.Pointer<ffi.Char> name,
  );
  ffi.Pointer<GtkIconPaintable> gtkIconThemeLookupIcon(
    ffi.Pointer<Gtk4IconTheme> theme,
    ffi.Pointer<ffi.Char> name,
    ffi.Pointer<ffi.Pointer<ffi.Char>> fallbacks,
    int size,
    int scale,
    int direction,
    int flags,
  );
  ffi.Pointer<GFile> gtkIconPaintableGetFile(
    ffi.Pointer<GtkIconPaintable> paintable,
  );
  ffi.Pointer<ffi.Char> gFileGetPath(ffi.Pointer<GFile> file);
  void gFree(ffi.Pointer<ffi.Void> memory);
  void gObjectUnref(ffi.Pointer<ffi.Void> object);
}

class Gtk4IconLookup implements GtkIconLookup {
  Gtk4IconLookup(this._bindings);

  final Gtk4IconBindings _bindings;

  @override
  String? findIcon(
    String name, {
    required int size,
    required int scale,
    String? themeName,
  }) {
    return ffi.using((arena) {
      final ffi.Pointer<Gtk4IconTheme> theme =
          themeName == null ? _defaultTheme() : _bindings.gtkIconThemeNew();
      if (theme == ffi.nullptr) {
        return null;
      }

      try {
        if (themeName != null) {
          final ffi.Pointer<ffi.Char> nativeThemeName =
              themeName.toNativeUtf8(allocator: arena).cast<ffi.Char>();
          _bindings.gtkIconThemeSetThemeName(theme, nativeThemeName);
        }

        final ffi.Pointer<ffi.Char> iconName = name.toNativeUtf8(allocator: arena).cast<ffi.Char>();
        if (_bindings.gtkIconThemeHasIcon(theme, iconName) == 0) {
          return null;
        }

        final ffi.Pointer<GtkIconPaintable> paintable = _bindings.gtkIconThemeLookupIcon(
          theme,
          iconName,
          ffi.nullptr,
          size,
          scale,
          _gtkTextDirectionNone,
          _gtkIconLookupFlagsNone,
        );
        if (paintable == ffi.nullptr) {
          return null;
        }

        try {
          final ffi.Pointer<GFile> file = _bindings.gtkIconPaintableGetFile(paintable);
          if (file == ffi.nullptr) {
            return null;
          }

          try {
            final ffi.Pointer<ffi.Char> path = _bindings.gFileGetPath(file);
            if (path == ffi.nullptr) {
              return null;
            }

            try {
              return path.cast<ffi.Utf8>().toDartString();
            } finally {
              _bindings.gFree(path.cast());
            }
          } finally {
            _bindings.gObjectUnref(file.cast());
          }
        } finally {
          _bindings.gObjectUnref(paintable.cast());
        }
      } finally {
        if (themeName != null) {
          _bindings.gObjectUnref(theme.cast());
        }
      }
    });
  }

  ffi.Pointer<Gtk4IconTheme> _defaultTheme() {
    final ffi.Pointer<GdkDisplay> display = _bindings.gdkDisplayGetDefault();
    return display == ffi.nullptr ? ffi.nullptr : _bindings.gtkIconThemeGetForDisplay(display);
  }
}

class _DynamicGtk4IconBindings implements Gtk4IconBindings {
  _DynamicGtk4IconBindings(this._lookup);

  final NativeSymbolLookup _lookup;

  @override
  ffi.Pointer<GdkDisplay> gdkDisplayGetDefault() => _gdkDisplayGetDefault();

  late final ffi.Pointer<GdkDisplay> Function() _gdkDisplayGetDefault =
      _lookup<ffi.NativeFunction<ffi.Pointer<GdkDisplay> Function()>>(
    'gdk_display_get_default',
  ).asFunction<ffi.Pointer<GdkDisplay> Function()>();

  @override
  ffi.Pointer<Gtk4IconTheme> gtkIconThemeGetForDisplay(
    ffi.Pointer<GdkDisplay> display,
  ) {
    return _gtkIconThemeGetForDisplay(display);
  }

  late final ffi.Pointer<Gtk4IconTheme> Function(ffi.Pointer<GdkDisplay>)
      _gtkIconThemeGetForDisplay =
      _lookup<ffi.NativeFunction<ffi.Pointer<Gtk4IconTheme> Function(ffi.Pointer<GdkDisplay>)>>(
    'gtk_icon_theme_get_for_display',
  ).asFunction<ffi.Pointer<Gtk4IconTheme> Function(ffi.Pointer<GdkDisplay>)>();

  @override
  ffi.Pointer<Gtk4IconTheme> gtkIconThemeNew() => _gtkIconThemeNew();

  late final ffi.Pointer<Gtk4IconTheme> Function() _gtkIconThemeNew =
      _lookup<ffi.NativeFunction<ffi.Pointer<Gtk4IconTheme> Function()>>(
    'gtk_icon_theme_new',
  ).asFunction<ffi.Pointer<Gtk4IconTheme> Function()>();

  @override
  void gtkIconThemeSetThemeName(
    ffi.Pointer<Gtk4IconTheme> theme,
    ffi.Pointer<ffi.Char> name,
  ) {
    _gtkIconThemeSetThemeName(theme, name);
  }

  late final void Function(ffi.Pointer<Gtk4IconTheme>, ffi.Pointer<ffi.Char>)
      _gtkIconThemeSetThemeName = _lookup<
          ffi.NativeFunction<
              ffi.Void Function(
                ffi.Pointer<Gtk4IconTheme>,
                ffi.Pointer<ffi.Char>,
              )>>(
    'gtk_icon_theme_set_theme_name',
  ).asFunction<void Function(ffi.Pointer<Gtk4IconTheme>, ffi.Pointer<ffi.Char>)>();

  @override
  int gtkIconThemeHasIcon(
    ffi.Pointer<Gtk4IconTheme> theme,
    ffi.Pointer<ffi.Char> name,
  ) {
    return _gtkIconThemeHasIcon(theme, name);
  }

  late final int Function(ffi.Pointer<Gtk4IconTheme>, ffi.Pointer<ffi.Char>) _gtkIconThemeHasIcon =
      _lookup<
          ffi.NativeFunction<
              ffi.Int Function(
                ffi.Pointer<Gtk4IconTheme>,
                ffi.Pointer<ffi.Char>,
              )>>(
    'gtk_icon_theme_has_icon',
  ).asFunction<int Function(ffi.Pointer<Gtk4IconTheme>, ffi.Pointer<ffi.Char>)>();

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
    return _gtkIconThemeLookupIcon(
      theme,
      name,
      fallbacks,
      size,
      scale,
      direction,
      flags,
    );
  }

  late final ffi.Pointer<GtkIconPaintable> Function(
    ffi.Pointer<Gtk4IconTheme>,
    ffi.Pointer<ffi.Char>,
    ffi.Pointer<ffi.Pointer<ffi.Char>>,
    int,
    int,
    int,
    int,
  ) _gtkIconThemeLookupIcon = _lookup<
      ffi.NativeFunction<
          ffi.Pointer<GtkIconPaintable> Function(
            ffi.Pointer<Gtk4IconTheme>,
            ffi.Pointer<ffi.Char>,
            ffi.Pointer<ffi.Pointer<ffi.Char>>,
            ffi.Int,
            ffi.Int,
            ffi.UnsignedInt,
            ffi.UnsignedInt,
          )>>(
    'gtk_icon_theme_lookup_icon',
  ).asFunction<
      ffi.Pointer<GtkIconPaintable> Function(
        ffi.Pointer<Gtk4IconTheme>,
        ffi.Pointer<ffi.Char>,
        ffi.Pointer<ffi.Pointer<ffi.Char>>,
        int,
        int,
        int,
        int,
      )>();

  @override
  ffi.Pointer<GFile> gtkIconPaintableGetFile(
    ffi.Pointer<GtkIconPaintable> paintable,
  ) {
    return _gtkIconPaintableGetFile(paintable);
  }

  late final ffi.Pointer<GFile> Function(ffi.Pointer<GtkIconPaintable>) _gtkIconPaintableGetFile =
      _lookup<ffi.NativeFunction<ffi.Pointer<GFile> Function(ffi.Pointer<GtkIconPaintable>)>>(
    'gtk_icon_paintable_get_file',
  ).asFunction<ffi.Pointer<GFile> Function(ffi.Pointer<GtkIconPaintable>)>();

  @override
  ffi.Pointer<ffi.Char> gFileGetPath(ffi.Pointer<GFile> file) {
    return _gFileGetPath(file);
  }

  late final ffi.Pointer<ffi.Char> Function(ffi.Pointer<GFile>) _gFileGetPath =
      _lookup<ffi.NativeFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<GFile>)>>(
    'g_file_get_path',
  ).asFunction<ffi.Pointer<ffi.Char> Function(ffi.Pointer<GFile>)>();

  @override
  void gFree(ffi.Pointer<ffi.Void> memory) => _gFree(memory);

  late final void Function(ffi.Pointer<ffi.Void>) _gFree =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Void>)>>(
    'g_free',
  ).asFunction<void Function(ffi.Pointer<ffi.Void>)>();

  @override
  void gObjectUnref(ffi.Pointer<ffi.Void> object) => _gObjectUnref(object);

  late final void Function(ffi.Pointer<ffi.Void>) _gObjectUnref =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Void>)>>(
    'g_object_unref',
  ).asFunction<void Function(ffi.Pointer<ffi.Void>)>();
}
