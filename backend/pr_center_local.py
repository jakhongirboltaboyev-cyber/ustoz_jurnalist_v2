"""Isolated synthetic integration server. Never loads dotenv or production DB."""
import argparse,sys,os
from pathlib import Path

def main():
 p=argparse.ArgumentParser();p.add_argument('--pr-source',type=Path,required=True);p.add_argument('--state',type=Path,required=True);p.add_argument('--web',type=Path);p.add_argument('--port',type=int,default=18906);a=p.parse_args()
 sys.path.insert(0,str(a.pr_source.resolve()))
 from pr_center.native_preflight import prepare
 prepare()
 from backend.app import create_app
 from fastapi.staticfiles import StaticFiles
 root=a.state.resolve();root.mkdir(parents=True,mode=0o700,exist_ok=True)
 def verifier(token,audience):
  if token!='synthetic-pr-integration':raise ValueError('Only synthetic test identity allowed')
  return {'sub':'synthetic-pr-integration','aud':audience}
 app=create_app('sqlite:///'+str(root/'synthetic_accounts.sqlite'),'synthetic-pr-only',verifier,testing=True,serve_web=False,transport_policy='render-edge-https',pr_center_root=root/'pr-data')
 if a.web:app.mount('/',StaticFiles(directory=a.web,html=True),name='local_flutter')
 import uvicorn
 uvicorn.run(app,host='127.0.0.1',port=a.port,proxy_headers=False,workers=1,access_log=False,log_level='warning')
if __name__=='__main__':main()
