import re,unicodedata
def canonical(s):
 s=unicodedata.normalize('NFC',s)
 s=re.sub(r"([oOgG])['‘’`ʻʼ]",lambda m:m[1]+'ʻ',s)
 return re.sub(r"(?<![oOgG])(?<=[A-Za-z])['‘’`ʻ](?=[A-Za-z])",'ʼ',s)
