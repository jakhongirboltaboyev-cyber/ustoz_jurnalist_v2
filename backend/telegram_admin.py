"""Manual-only webhook administration. Never executed by app startup/CI.
No local dotenv files, no token arguments, no dropping pending updates.
"""
import argparse
import json
import os
import ssl
import time
from pathlib import Path
from urllib.request import urlopen
import certifi
from backend.cloud_config import CloudSettings
from backend.telegram_bot import Bot


def backup_settings(bot, folder):
    folder = Path(folder)
    folder.mkdir(parents=True,exist_ok=True,mode=0o700)
    data = {'webhook':bot.call('getWebhookInfo'),
            'menu':bot.call('getChatMenuButton'), 'commands':bot.call('getMyCommands')}
    path = folder/('webhook-before-'+str(time.time_ns())+'.json')
    fd = os.open(path,os.O_WRONLY|os.O_CREAT|os.O_EXCL,0o600)
    with os.fdopen(fd,'w') as stream: json.dump(data,stream)
    return path


def ensure_ready(url):
    try:
        with urlopen(url.rstrip('/')+'/ready',timeout=20,
                     context=ssl.create_default_context(cafile=certifi.where())) as response:
            if response.status != 200 or json.load(response).get('status') != 'ready':
                raise ValueError()
    except Exception:
        raise RuntimeError('Public cloud readiness check failed') from None


def apply_webhook(settings, *, confirm_bot, backup_dir, remove=False):
    if confirm_bot != settings.bot_username:
        raise ValueError('Explicit matching --confirm-bot required')
    bot = Bot(settings.token,settings.mini_app_url)
    me = bot.call('getMe')
    if not me.get('is_bot') or me.get('username','').lower() != settings.bot_username.lower():
        raise ValueError('Bot identity mismatch; no changes applied')
    if not remove:
        ensure_ready(settings.mini_app_url)
    backup_settings(bot,backup_dir)
    if remove:
        bot.call('deleteWebhook',{'drop_pending_updates':False})
        if bot.call('getWebhookInfo').get('url'):
            raise RuntimeError('Webhook removal was not confirmed')
    else:
        url = settings.mini_app_url.rstrip('/')+'/telegram/webhook'
        bot.call('setWebhook',{'url':url,'secret_token':settings.webhook_secret,
                  'max_connections':2,'allowed_updates':['message'],'drop_pending_updates':False})
        if bot.call('getWebhookInfo').get('url') != url:
            raise RuntimeError('Webhook URL verification failed')
        bot.call('setMyCommands',{'commands':[
            {'command':'start','description':'Ustoz jurnalistni ochish'},
            {'command':'app','description':'Ilovani ochish'},
            {'command':'help','description':'Qisqa yordam'}]})
        menu={'type':'web_app','text':'Ilovani ochish','web_app':{'url':settings.mini_app_url}}
        bot.call('setChatMenuButton',{'menu_button':menu})
        actual=bot.call('getChatMenuButton')
        if actual.get('type') != 'web_app' or actual.get('web_app',{}).get('url') != settings.mini_app_url:
            raise RuntimeError('Menu verification failed; inspect saved settings before retrying')


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description='Manual webhook change; stop the matching poller first')
    group=parser.add_mutually_exclusive_group(required=True)
    group.add_argument('--apply-webhook',action='store_true')
    group.add_argument('--remove-webhook',action='store_true')
    parser.add_argument('--confirm-bot',required=True)
    parser.add_argument('--backup-dir',type=Path,required=True)
    args=parser.parse_args()
    try:
        apply_webhook(CloudSettings.from_environ(),confirm_bot=args.confirm_bot,
                      backup_dir=args.backup_dir,remove=args.remove_webhook)
    except Exception:
        raise SystemExit('Webhook administration failed; private details suppressed. Inspect configuration and the private backup before retrying.') from None
    print('Requested webhook state verified. Pending updates were retained.')
