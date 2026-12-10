"""Locale dispatch for the hint templates: hints.get("en"|"ru")."""
from hints_en import En
from hints_ru import Ru

_T = {"en": En, "ru": Ru}


def get(locale):
    return _T.get(locale, En)()
