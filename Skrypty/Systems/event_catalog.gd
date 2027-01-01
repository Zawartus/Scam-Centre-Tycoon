extends RefCounted

# Identyfikatory są częścią zapisu gry. Przykłady w tests/events.gd.
# tier 0..3, title, body, options (text, hint, result, delta, next, delay).
# Opcjonalnie art (Texture2D), min_day, level, risk, once, followup.
const DATA := {}
