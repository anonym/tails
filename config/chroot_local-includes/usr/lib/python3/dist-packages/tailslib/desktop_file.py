"""Read and change desktop entry files.

We use GLib.KeyFile, because that's what GLib, GNOME, and Flatpak
use to read these files.
"""

from collections.abc import Mapping
from pathlib import Path

from gi.repository import GLib

DESKTOP_GROUP = GLib.KEY_FILE_DESKTOP_GROUP
# Pass this instead of a language to get or set an untranslated value
UNTRANSLATED = "C"


def load(path: Path | str) -> GLib.KeyFile:
    """Load the file at path.

    Keep comments and translations."""
    key_file = GLib.KeyFile()
    flags = GLib.KeyFileFlags.KEEP_COMMENTS | GLib.KeyFileFlags.KEEP_TRANSLATIONS
    key_file.load_from_file(str(path), flags)
    return key_file


def has_key(key_file: GLib.KeyFile, group: str, key: str) -> bool:
    # PyGObject does not expose GLib.KeyFile.has_key()
    if not key_file.has_group(group):
        return False
    keys, _ = key_file.get_keys(group)
    return key in keys


def translations(key_file: GLib.KeyFile, group: str, key: str) -> list[str]:
    """Return the languages key is translated into, e.g. pt_BR."""
    keys, _ = key_file.get_keys(group)
    return [k[len(key) + 1 : -1] for k in keys if k.startswith(f"{key}[")]


def remove_translations(key_file: GLib.KeyFile, group: str, key: str):
    for language in translations(key_file, group, key):
        key_file.remove_key(group, f"{key}[{language}]")


def set_localized(
    key_file: GLib.KeyFile,
    group: str,
    key: str,
    values: Mapping[str, str | list[str]],
):
    """Set key to the value of each language in values.

    Use UNTRANSLATED as the language of the untranslated value."""
    for language, value in values.items():
        if language == UNTRANSLATED:
            if isinstance(value, list):
                key_file.set_string_list(group, key, value)
            else:
                key_file.set_string(group, key, value)
        elif isinstance(value, list):
            key_file.set_locale_string_list(group, key, language, value)
        else:
            key_file.set_locale_string(group, key, language, value)
