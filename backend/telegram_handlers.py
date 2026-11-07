"""Pure command handler for the cloud launcher; no network or secret access."""
from urllib.parse import urlsplit, urlunsplit
import re


def reply_for_update(update, mini_app_url, bot_username='ustozjurnalistbot'):
    message = update.get('message')
    if not isinstance(message, dict):
        return None
    chat = message.get('chat')
    if not isinstance(chat, dict) or chat.get('type') != 'private':
        return None
    chat_id = chat.get('id')
    if type(chat_id) is not int or not 0 < chat_id < 2**52:
        return None
    text = message.get('text')
    if not isinstance(text, str) or not text.startswith('/'):
        return None
    word = text.split(maxsplit=1)[0]
    command, separator, mention = word.partition('@')
    if separator and mention.lower() != bot_username.lower():
        return None
    if command not in ('/start', '/app', '/help'):
        return None
    words=text.split(maxsplit=1)
    if command=='/start' and len(words)==2 and re.fullmatch(r'link_[A-Za-z0-9_-]{32,64}',words[1]):
        parsed=urlsplit(mini_app_url)
        mini_app_url=urlunsplit((parsed.scheme,parsed.netloc,parsed.path,parsed.query,'/account-link/'+words[1][5:]))
    return {'chat_id': chat_id,
            'text': 'Ustoz jurnalist — Yana bir qadam.\nUstaxona va Kurslar — ilovada. Ochish uchun tugmani bosing.',
            'reply_markup': {'inline_keyboard': [[{
                'text': '📱 Ilovani ochish', 'web_app': {'url': mini_app_url}}]]}}
