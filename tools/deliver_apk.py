#!/usr/bin/env python3
"""Send this app's APK to the Telegram group and leave exactly one copy of it.

The order is one file only: a group that accumulates one APK per night is a
group nobody scrolls. So this deletes every earlier message that carries this
app's APK, then sends the new one. Two rules keep that safe in a shared group:

  - it only deletes messages whose caption carries this app's marker, which is
    the app name this app itself puts in its own caption;
  - it never deletes anything else, and it prints what it deleted.

Read the message back afterwards: a send that returns without raising and a
message that exists in the group are two different claims, and the second is
the one that matters.

Usage: python3 tools/deliver_apk.py proof/plumberexam-1.0.0+1.apk "1.0.0+1" "ما تغيّر"
The caption is built here, in Arabic, naming the app and the version.
"""

import asyncio
import os
import sys

from telethon import TelegramClient
from telethon.sessions import StringSession

GROUP = -5376832409  # the "Apks" group
MARKER = 'plumberexam'
APP_AR = 'تحضير امتحان السباكة 2027'
VAULT = '/home/sandbox/.vault'
SESSION = os.environ.get('TG_SESSION', f'{VAULT}/telegram-user-session-021307/password')
API_ID = os.environ.get('TG_API_ID', f'{VAULT}/telegram-backup-api-id-ffa886/password')
API_HASH = os.environ.get('TG_API_HASH', f'{VAULT}/telegram-backup-api-hash-de33b3/password')


def read(path):
    with open(path, encoding='utf-8') as fh:
        return fh.read().strip()


async def main():
    apk_path, version = sys.argv[1], sys.argv[2]
    change = sys.argv[3] if len(sys.argv) > 3 else 'بناء كامل جديد'
    session = read(SESSION)
    api_id = int(read(API_ID))
    api_hash = read(API_HASH)

    caption = f'{APP_AR} — الإصدار {version}\n{change}'

    client = TelegramClient(StringSession(session), api_id, api_hash)
    await client.start()
    # A fresh StringSession has an empty entity cache, so the numeric id has to
    # be warmed before it can be used.
    await client.get_dialogs()

    removed = 0
    async for message in client.iter_messages(GROUP, limit=200):
        if message.document and message.message and MARKER in message.message:
            await message.delete()
            removed += 1
            print(f'deleted earlier {message.id}')

    sent = await client.send_file(
        GROUP,
        apk_path,
        caption=caption,
        force_document=True,
        parse_mode=None,
    )
    # Read it back: id, name, size and caption, from the server, not from the
    # call that sent it.
    check = await client.get_messages(GROUP, ids=[sent.id])
    message = check[0] if isinstance(check, list) else check
    print(f'removed={removed}')
    print(f'id={message.id}')
    print(f'file={message.file.name}')
    print(f'size={message.file.size}')
    print(f'caption={message.message!r}')
    if not message.file or MARKER not in (message.message or ''):
        raise SystemExit('the message read back does not carry the APK')
    await client.disconnect()


if __name__ == '__main__':
    asyncio.run(main())
