"""Private bot launcher. Configure explicitly; no silent webhook replacement.
Token/Telegram message contents are never printed, even for network errors.
"""
import argparse
import json
import os
import time
import ssl
import certifi
from pathlib import Path
from urllib.parse import urlsplit
from urllib.request import Request, urlopen
from dotenv import load_dotenv

ROOT = Path(__file__).resolve().parent


def public_url(value):
    uri = urlsplit(value)
    if (uri.scheme != 'https' or not uri.hostname or uri.username or uri.password
            or uri.query or uri.fragment or uri.hostname in ('localhost','127.0.0.1','::1')
            or uri.hostname.endswith('.local')):
        raise ValueError('Public HTTPS URL is required')
    return value


class Bot:
    def __init__(self, token, url):
        if not token:
            raise ValueError('Private token is missing')
        self.token = token
        self.url = public_url(url) if url else ''

    def call(self, method, data=None):
        request = Request('https://api.telegram.org/bot'+self.token+'/'+method,
                          data=json.dumps(data or {}).encode(),
                          headers={'Content-Type':'application/json'}, method='POST')
        try:
            with urlopen(request, timeout=40,
                         context=ssl.create_default_context(cafile=certifi.where())) as response:
                result = json.load(response)
            if not result.get('ok'):
                raise ValueError()
            return result['result']
        except Exception:
            # urllib errors contain URLs, which would expose the bot token.
            raise RuntimeError('Telegram request failed: '+method) from None

    def verify(self):
        me = self.call('getMe')
        if me.get('username','').lower() != 'ustozjurnalistbot' or not me.get('is_bot'):
            raise ValueError('Token does not belong to @ustozjurnalistbot')
        return me

    def configure(self, replace_webhook=False):
        public_url(self.url)
        self.verify()
        hook = self.call('getWebhookInfo')
        previous = {'webhook':hook, 'commands':self.call('getMyCommands'),
                    'menu':self.call('getChatMenuButton')}
        folder = Path.home()/'Library/Application Support/UstozJurnalistServer/telegram'
        folder.mkdir(parents=True, exist_ok=True, mode=0o700)
        path = folder/('before-'+str(time.time_ns())+'.json')
        fd = os.open(path, os.O_WRONLY|os.O_CREAT|os.O_EXCL, 0o600)
        with os.fdopen(fd,'w') as out:
            json.dump(previous,out)
        if hook.get('url') and not replace_webhook:
            raise ValueError('Existing webhook saved. Use --replace-webhook only for the authorized replacement.')
        # Do not delete pending messages. No user chat/history/data deletion.
        if hook.get('url'):
            self.call('deleteWebhook', {'drop_pending_updates':False})
        self.call('setMyCommands', {'commands':[
            {'command':'start','description':'Ustoz jurnalistni ochish'},
            {'command':'app','description':'Ilovani ochish'},
            {'command':'help','description':'Qisqa yordam'}]})
        self.call('setChatMenuButton', {'menu_button':{
            'type':'web_app','text':'Ilovani ochish','web_app':{'url':self.url}}})
        print('Bot verified and menu configured. Previous settings saved privately.')

    def run(self):
        public_url(self.url)
        self.verify()
        if self.call('getWebhookInfo').get('url'):
            raise ValueError('Webhook is active; polling was not started.')
        folder = Path.home()/'Library/Application Support/UstozJurnalistServer/telegram'
        folder.mkdir(parents=True,exist_ok=True,mode=0o700)
        offset_file = folder/'offset.txt'
        offset = int(offset_file.read_text()) if offset_file.exists() else 0
        while True:
            try:
                for item in self.call('getUpdates', {'offset':offset,'timeout':25,
                                                    'allowed_updates':['message']}):
                    message = item.get('message',{})
                    command = message.get('text','').split(' ',1)[0].split('@',1)[0]
                    if message.get('chat',{}).get('type') == 'private' and command in ('/start','/app','/help'):
                        self.call('sendMessage', {'chat_id':message['chat']['id'],
                            'text':'Ustoz jurnalist — Yana bir qadam.\nKurslar, Tahlilchi, O‘girish, CV va Fake News — barchasi ilovada. Ochish uchun tugmani bosing.',
                            'reply_markup':{'inline_keyboard':[[{'text':'📱 Ilovani ochish',
                                              'web_app':{'url':self.url}}]]}})
                    offset = item['update_id']+1
                    fd = os.open(offset_file, os.O_WRONLY|os.O_CREAT|os.O_TRUNC, 0o600)
                    with os.fdopen(fd,'w') as out:
                        out.write(str(offset))
            except RuntimeError:
                print('Telegram connection interrupted; retrying. No private data logged.', flush=True)
                time.sleep(5)


if __name__ == '__main__':
    load_dotenv(ROOT/'telegram.env')
    parser = argparse.ArgumentParser()
    parser.add_argument('--configure',action='store_true')
    parser.add_argument('--replace-webhook',action='store_true')
    parser.add_argument('--run',action='store_true')
    args = parser.parse_args()
    try:
        bot = Bot(os.environ.get('TELEGRAM_BOT_TOKEN',''),
                  os.environ.get('TELEGRAM_MINI_APP_URL',''))
        if args.configure: bot.configure(args.replace_webhook)
        if args.run: bot.run()
        if not args.configure and not args.run:
            bot.verify()
            print('Verified @ustozjurnalistbot. No settings changed.')
    except (ValueError,RuntimeError) as error:
        raise SystemExit(str(error)) from None
