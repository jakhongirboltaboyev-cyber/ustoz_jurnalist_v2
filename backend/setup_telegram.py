"""Owner-only terminal prompt. Token is not echoed or passed on command line."""
import getpass
import os
import re
from pathlib import Path

if __name__ == '__main__':
    path = Path(__file__).resolve().parent / 'telegram.env'
    if path.exists():
        raise SystemExit('telegram.env already exists; kept unchanged.')
    token = getpass.getpass('BotFather API Token (hidden): ').strip()
    if not re.fullmatch(r'[0-9]{5,20}:[A-Za-z0-9_-]{20,150}', token):
        raise SystemExit('Token format is invalid. Nothing saved.')
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    with os.fdopen(fd, 'w') as out:
        out.write('TELEGRAM_BOT_TOKEN='+token+'\n')
        out.write('TELEGRAM_BOT_USERNAME=ustozjurnalistbot\n')
        out.write('TELEGRAM_MINI_APP_URL=\n')
    print('Saved privately:', path)
    print('Add your public HTTPS Mini App URL before configuring the bot.')
