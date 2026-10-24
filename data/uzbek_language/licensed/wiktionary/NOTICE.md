# Uzbek headword data attribution

This separable dictionary data package is adapted from the Uzbek sections of
English and Russian Wiktionary, by their respective contributors, extracted by
Kaikki.org / Wiktextract from the 2026-10-01 Wikimedia dumps (English extraction
2026-10-21, Russian extraction 2026-10-18). Retrieved 2026-10-24.

Sources: https://kaikki.org/dictionary/Uzbek/ and
https://kaikki.org/ruwiktionary/Узбекский/ . Each entry's original page URL and sense
IDs are preserved in records.json and upstream/headwords.json. Attribution to
contributors and page revision histories: open the linked Wiktionary entry and
its History tab. Source hashes are in upstream/metadata.json.

Data license: Creative Commons Attribution-ShareAlike 4.0 International.
https://creativecommons.org/licenses/by-sa/4.0/ . Full terms: LICENSE.txt.
https://en.wiktionary.org/wiki/Wiktionary:Copyrights
https://foundation.wikimedia.org/wiki/Policy:Terms_of_Use#7._Licensing_of_Content

Changes by Ustoz jurnalist: single-token/headword filtering, excluded marked
misspellings, obsolete/dialectal/ambiguous records, apostrophe normalization,
deduplication, explicit script pairs, derived Ş/Ğ/Ö/Ç and Cyrillic spellings.
The adapted data remains CC BY-SA 4.0. This notice does not relicense the
application source. If distributing adapted data, include attribution, license,
modification notice and access to the adapted data under this same license.

This is a community dictionary, NOT an officially certified comprehensive
Uzbek spelling dictionary. Template-generated inflections and corpus frequency
lists were not imported as correct headwords. Derived script forms and runtime
nominal inflections require further independent linguistic review.

Rebuild: dart tool/build_language_pack.dart. Download filenames and hashes are
recorded in upstream/metadata.json; upstream/extract.py reproduces extraction
when the corresponding pinned raw JSONL files are provided in that directory.
