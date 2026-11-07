"""Local release browser smoke test. No real login or production writes.
Requires dev-only playwright and Chrome. Source of screenshots is a fresh build.
"""
import argparse
import functools
import http.server
import json
from pathlib import Path
import threading
from playwright.sync_api import sync_playwright

p=argparse.ArgumentParser();p.add_argument('--web',default='build/web');p.add_argument('--out',default='docs/final_20261107/screenshots');a=p.parse_args()
out=Path(a.out);out.mkdir(parents=True,exist_ok=True)
class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self,*args):pass
handler=functools.partial(Quiet,directory=str(Path(a.web).resolve()))
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),handler)
threading.Thread(target=server.serve_forever,daemon=True).start()
base=f'http://127.0.0.1:{server.server_port}'
errors=[];results={}
try:
    with sync_playwright() as pw:
        browser=pw.chromium.launch(executable_path='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless=True)
        context=browser.new_context(viewport={'width':390,'height':844},device_scale_factor=1)
        page=context.new_page();page.on('pageerror',lambda e:errors.append(str(e)))
        page.goto(base);page.wait_for_timeout(5000)
        placeholder=page.locator('flt-semantics-placeholder')
        if placeholder.count():placeholder.dispatch_event('click')
        page.screenshot(path=str(out/'miniapp-initial.png'),full_page=True)
        print('Release loaded', flush=True)
        print('JS errors:', errors, flush=True)
        page.get_by_text('Ustaxona',exact=True).last.wait_for(timeout=10000)
        page.screenshot(path=str(out/'miniapp-workshop.png'),full_page=True)
        for label in ['Bosh sahifa','Hamjamiyat','Media','Profil','CV']:
            assert page.get_by_text(label,exact=True).count()==0,label
        results['two_tabs_no_forbidden_navigation']=True
        # Fixed 390x844 test viewport: observed bottom navigation hit target.
        page.mouse.click(292,800);page.wait_for_timeout(1500)
        page.screenshot(path=str(out/'miniapp-courses.png'),full_page=True)
        assert page.get_by_text('Jurnalistika — ilk qadam',exact=False).count()>0 or page.get_by_label('Jurnalistika — ilk qadam',exact=False).count()>0
        assert page.get_by_text('Abituriyent jurnalist',exact=False).count()>0 or page.get_by_label('Abituriyent jurnalist',exact=False).count()>0
        results['published_courses_visible']=True
        page.set_viewport_size({'width':844,'height':390});page.wait_for_timeout(500)
        page.screenshot(path=str(out/'miniapp-landscape.png'),full_page=True)
        page.goto(base+'/#/cv');page.wait_for_timeout(2500)
        placeholder=page.locator('flt-semantics-placeholder')
        if placeholder.count():placeholder.dispatch_event('click')
        assert page.get_by_text('Bu manzil mavjud emas.',exact=True).count()>0
        page.screenshot(path=str(out/'miniapp-denied-cv-deeplink.png'),full_page=True)
        results['legacy_cv_deeplink_denied']=True
        results['javascript_errors']=errors
        assert not errors,errors
        browser.close()
finally:
    server.shutdown();server.server_close()
(out.parent/'BROWSER_RESULTS.json').write_text(json.dumps(results,ensure_ascii=False,indent=2)+'\n')
print(json.dumps(results,ensure_ascii=False))
