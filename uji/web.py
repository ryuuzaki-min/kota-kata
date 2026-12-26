"""Uji versi web: sentuhan, simpan-muat, dan tanpa internet. python3 uji/web.py <folder foto>"""
import sys,threading,http.server,functools,time
from playwright.sync_api import sync_playwright
F=sys.argv[1]
class H(http.server.SimpleHTTPRequestHandler):
    def log_message(s,*a): pass
srv=http.server.ThreadingHTTPServer(('127.0.0.1',8123),functools.partial(H,directory='build/web'))
threading.Thread(target=srv.serve_forever,daemon=True).start()
with sync_playwright() as p:
    c=p.chromium.launch_persistent_context('/tmp/prof%d'%time.time(),executable_path='/usr/bin/google-chrome',headless=True,viewport={'width':412,'height':870},has_touch=True,is_mobile=True,args=['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader','--no-sandbox'])
    g=c.pages[0];log=[]
    g.on('console',lambda m:log.append(m.text) if m.type in('error','warning') else None);g.on('pageerror',lambda e:log.append('JS '+str(e)))
    g.goto('http://127.0.0.1:8123/');t=time.time();time.sleep(14);g.screenshot(path=F+'/w1.png')
    g.touchscreen.tap(105,640);time.sleep(1.5)
    for h in 'budi': g.keyboard.press(h);time.sleep(.25)
    g.screenshot(path=F+'/w1b.png');g.keyboard.press('Enter')
    time.sleep(9);g.screenshot(path=F+'/w2.png')
    g.touchscreen.tap(130,400);time.sleep(4);g.screenshot(path=F+'/w3.png')
    for x,y in((60,785),(140,785)): g.touchscreen.tap(x,y);time.sleep(.5)
    time.sleep(3);g.screenshot(path=F+'/w4.png')
    print('SW siap:',g.evaluate("navigator.serviceWorker.ready.then(r=>!!r.active)"),'berkas:',g.evaluate("caches.keys().then(async k=>k+' '+(await (await caches.open(k[0])).keys()).length)"))
    srv.shutdown();srv.server_close()
    g.reload();time.sleep(14);g.screenshot(path=F+'/w5.png')
    print('masalah:',set(log));c.close()
