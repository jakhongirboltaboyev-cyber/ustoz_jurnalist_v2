For evaluation, Hunspell dictionaries are required. The files `uz_Latn_UZ.aff` and `uz_Latn_UZ.dic` can be obtained from the [Releases](https://github.com/uzbek-spell/spellchecker/releases) page and should be placed in the same directory.

The following shell command performs the analysis:

```sh
hunspell -d uz_Latn_UZ -m input.txt > output.txt
```

Subsequently, word forms are aligned with their lemmas using the Python script:

```sh
python process.py
```
