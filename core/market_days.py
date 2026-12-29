"""Giorni feriali di mercato chiuso, ricavati dai dati e non da un calendario scritto a mano.

Un giorno feriale tra la prima e l'ultima data di una serie che non ha alcun punto e' un giorno in cui nessuno
strumento ha un prezzo (Natale, Capodanno, Pasqua...). Le quotazioni mancanti per un solo strumento non passano di
qui: lo storico unisce le date di tutti gli strumenti e il recupero dalla rete ("Aggiorna quotazioni", "Ripara
buchi") riempie prima i giorni in cui qualcuno ha un prezzo.
"""
from __future__ import annotations

from typing import Any, Iterable

import pandas as pd


def _to_day(value: Any) -> pd.Timestamp | None:
    if value is None:
        return None
    try:
        parsed = pd.Timestamp(value)
    except (TypeError, ValueError):
        return None
    if pd.isna(parsed):
        return None
    return parsed.tz_localize(None).normalize() if parsed.tzinfo else parsed.normalize()


def closed_weekdays(dates: Iterable[Any], *, min_coverage: float = 0.8) -> list[str]:
    """Date ISO dei giorni feriali senza alcun punto tra la prima e l'ultima data.

    Restituisce [] con meno di due date valide e per le serie rade (settimanali, mensili): se i punti coprono meno
    di `min_coverage` dei giorni feriali del periodo, i giorni senza punto non sono chiusure ma la cadenza della serie.
    """
    days = {d for d in (_to_day(v) for v in dates) if d is not None}
    if len(days) < 2:
        return []
    expected = pd.bdate_range(min(days), max(days))
    if len(expected) == 0:
        return []
    present = [d for d in expected if d in days]
    if len(present) / len(expected) < float(min_coverage):
        return []
    return [d.strftime("%Y-%m-%d") for d in expected if d not in days]
