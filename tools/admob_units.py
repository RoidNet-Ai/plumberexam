#!/usr/bin/env python3
"""Create this app's five AdMob ad units once its AdMob app record exists.

The AdMob API can create ad units but not apps, so the app record is the one
step that cannot be done from here: create "airfryerrecipes" (Android,
com.roidnet.airfryerrecipes) in AdMob, then run this with the app id it gets.

  python3 tools/admob_units.py --app-id ca-app-pub-1953373847953177~XXXXXXXXXX

Prints the five unit ids as dart-define lines for the release workflow, and
writes them to store/admob_units.json. Never prints the token.
"""
import argparse, json, os, subprocess, sys, urllib.request

PUBLISHER = 'pub-1953373847953177'
UNITS = [
    ('airfryerrecipes_banner', 'BANNER'),
    ('airfryerrecipes_interstitial', 'INTERSTITIAL'),
    ('airfryerrecipes_app_open', 'APP_OPEN'),
    ('airfryerrecipes_native', 'NATIVE'),
    ('airfryerrecipes_rewarded', 'REWARDED'),
]


def token():
    client_id = open('/home/sandbox/.vault/admob-oauth-client-be29ac/username').read().strip()
    client_secret = open('/home/sandbox/.vault/admob-oauth-client-be29ac/password').read().strip()
    refresh = open('/home/sandbox/.vault/admob-refresh-token-145441/password').read().strip()
    body = f'client_id={client_id}&client_secret={client_secret}&refresh_token={refresh}&grant_type=refresh_token'
    out = subprocess.run(
        ['curl', '-s', '-X', 'POST', 'https://oauth2.googleapis.com/token', '-d', body],
        capture_output=True, text=True, check=True).stdout
    return json.loads(out)['access_token']


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--app-id', required=True, help='ca-app-pub-...~... of the AdMob app')
    args = ap.parse_args()
    tok = token()
    made = {}
    for name, fmt in UNITS:
        payload = json.dumps({'adUnitId': name, 'appId': args.app_id,
                              'adFormat': fmt, 'displayName': name}).encode()
        req = urllib.request.Request(
            f'https://admob.googleapis.com/v1/accounts/{PUBLISHER}/adUnits',
            data=payload, method='POST',
            headers={'Authorization': 'Bearer ' + tok, 'Content-Type': 'application/json'})
        with urllib.request.urlopen(req, timeout=60) as r:
            made[name] = json.loads(r.read())['adUnitId']
        print(f'{name}: {made[name]}')
    with open('store/admob_units.json', 'w') as fh:
        json.dump(made, fh, indent=1)
    print('\n--dart-define lines for the release lane:')
    for name, unit in made.items():
        print(f'ADMOB_{name.split("_", 1)[1].upper()}_ANDROID={unit}')


if __name__ == '__main__':
    main()
