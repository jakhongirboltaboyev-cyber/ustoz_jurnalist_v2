"""Bounded public Telegram preview reader. Image/video bytes are never downloaded."""
import datetime
import html
import json
from html.parser import HTMLParser
import re
import ssl
import threading
import time
from pathlib import Path
from urllib.request import Request, urlopen

CHANNEL='ustozjurnalist'
class PreviewParser(HTMLParser):
    def __init__(self):
        super().__init__();self.cards=[];self.current=None;self.depth=0;self.parts=[]
    def handle_starttag(self,tag,attrs):
        a=dict(attrs);classes=a.get('class','').split()
        if 'tgme_widget_message' in classes and a.get('data-post','').startswith(CHANNEL+'/'):
            if self.current:self.finish()
            source='https://t.me/'+a['data-post'];self.current={'id':'news:'+a['data-post'].replace('/','-'),'source_url':source,'target_url':source,'image_url':'','published_at':0};self.parts=[];self.depth=0
        if self.current is None:return
        if 'tgme_widget_message_text' in classes:self.depth=1
        elif self.depth and tag not in ('br','img','hr','input','meta','link'):self.depth+=1
        if tag=='br' and self.depth:self.parts.append(' ')
        if tag=='a':
            href=a.get('href','')
            if re.match(r'^https://(?:www\.)?instagram\.com/',href):self.current['target_url']=href
            style=a.get('style','')
            if 'tgme_widget_message_photo_wrap' in classes:
                match=re.search(r'background-image\s*:\s*url\([\'"]?(https://[^\'"\)]+)',style)
                if match:self.current['image_url']=html.unescape(match.group(1))
        if tag=='time' and a.get('datetime'):
            try:self.current['published_at']=int(datetime.datetime.fromisoformat(a['datetime'].replace('Z','+00:00')).timestamp())
            except ValueError:pass
    def handle_endtag(self,tag):
        if self.depth and tag not in ('br','img','hr','input','meta','link'):self.depth-=1
    def handle_data(self,text):
        if self.current is not None and self.depth:self.parts.append(text)
    def finish(self):
        text=' '.join(' '.join(self.parts).split())
        if text:
            self.current['title']=text[:140];self.current['summary']=text[140:600];self.cards.append(self.current)
        self.current=None
    def result(self):
        if self.current:self.finish()
        return sorted(self.cards,key=lambda c:c['published_at'],reverse=True)[:20]

def parse_preview(raw):
    parser=PreviewParser();parser.feed(raw);return parser.result()

_lock=threading.Lock();_cached=[];_next=0

def channel_cards():
    global _next,_cached
    if time.monotonic()<_next:return list(_cached)
    with _lock:
        if time.monotonic()<_next:return list(_cached)
        try:
            request=Request('https://t.me/s/'+CHANNEL,headers={'User-Agent':'UstozJurnalist-LinkPreview/1.0'})
            with urlopen(request,timeout=6,context=ssl.create_default_context()) as response:
                raw=response.read(512001)
            if len(raw)>512000:raise ValueError('Preview too large')
            fresh=parse_preview(raw.decode('utf-8'))
            if fresh:_cached=fresh
        except Exception:
            if not _cached:
                try:_cached=json.loads((Path(__file__).resolve().parent.parent/'assets/news/channel.json').read_text())['items'][:20]
                except (OSError,ValueError,KeyError):_cached=[]
        _next=time.monotonic()+600
        return list(_cached)
