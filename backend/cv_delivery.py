"""Ephemeral authenticated PDF delivery for Telegram WebViews (no disk files)."""
import base64
import binascii
import secrets
import threading
import time
from fastapi import Depends, HTTPException, Response
from pydantic import BaseModel, Field

class PdfUpload(BaseModel):
    pdf_base64: str = Field(min_length=16,max_length=2_800_000)

class EphemeralPdfs:
    def __init__(self):self.files={};self.lock=threading.Lock()
    def put(self,owner,data):
        now=time.monotonic()
        with self.lock:
            self.files={k:v for k,v in self.files.items() if v[0]>now}
            # One active export per owner keeps free hosting memory bounded.
            self.files={k:v for k,v in self.files.items() if v[1]!=owner}
            if len(self.files)>=16:raise HTTPException(503,'PDF xizmati band; qayta urinib ko‘ring')
            key=secrets.token_urlsafe(32);self.files[key]=(now+300,owner,data)
        return key
    def purge_owner(self,owner):
        with self.lock:self.files={k:v for k,v in self.files.items() if v[1]!=owner}
    def get(self,key):
        with self.lock:
            value=self.files.get(key)
            if value is None or value[0]<=time.monotonic():
                self.files.pop(key,None);raise HTTPException(404,'PDF muddati tugagan')
            return value[2]

def install_pdf_routes(app,auth):
    store=EphemeralPdfs();app.state.pdf_store=store
    @app.post('/v1/cv/downloads')
    def upload(body:PdfUpload,who=Depends(auth)):
        try:data=base64.b64decode(body.pdf_base64,validate=True)
        except (ValueError,binascii.Error):raise HTTPException(422,'PDF yaroqsiz') from None
        if not data.startswith(b'%PDF-') or len(data)>2_000_000 or b'%%EOF' not in data[-1024:]:raise HTTPException(422,'PDF yaroqsiz yoki juda katta')
        key=store.put(who.user_id,data);return {'path':'/v1/cv/downloads/'+key,'expires_in':300}
    @app.get('/v1/cv/downloads/{key}')
    def download(key:str):
        return Response(store.get(key),media_type='application/pdf',headers={'Content-Disposition':'attachment; filename="ustoz-cv.pdf"','Cache-Control':'no-store','Referrer-Policy':'no-referrer'})
