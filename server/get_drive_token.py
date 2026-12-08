"""Run this ONCE on own computer to get the Google Drive refresh token for the server.

Before running (see README, section "Saving uploads to Google Drive"):
  1. Create an OAuth client of type "Desktop app" in Google Cloud Console (Drive API enabled).
  2. Download its JSON file and save it next to this script as client_secret.json.
  3. pip install google-auth-oauthlib
  4. python get_drive_token.py            (or: python get_drive_token.py path/to/file.json)

A browser opens: sign in with the Google account whose Drive should receive the uploads.
The script prints three values. Put them in Render as environment variables.
NEVER commit client_secret.json or these values to Git.
"""
import json
import sys

from google_auth_oauthlib.flow import InstalledAppFlow

SCOPES = ["https://www.googleapis.com/auth/drive.file"]   # only files this app creates

path = sys.argv[1] if len(sys.argv) > 1 else "client_secret.json"
flow = InstalledAppFlow.from_client_secrets_file(path, SCOPES)
creds = flow.run_local_server(port=0, access_type="offline", prompt="consent")

if not creds.refresh_token:
    sys.exit("No refresh token returned. Remove this app's access at myaccount.google.com/permissions and run again.")

info = json.load(open(path))
client = info.get("installed") or info.get("web")
print("\nSet these as environment variables in Render:\n")
print(f"GOOGLE_CLIENT_ID={client['client_id']}")
print(f"GOOGLE_CLIENT_SECRET={client['client_secret']}")
print(f"GOOGLE_REFRESH_TOKEN={creds.refresh_token}")
