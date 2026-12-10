"""Save uploaded images into the team's Google Drive (so Colab can read them).

How it works
- The server acts as a real Google user through an OAuth *refresh token*
  (a service account cannot own files in a normal My Drive, it has no storage quota).
- Scope is `drive.file`: the app can only see files/folders it created itself.
  So the server creates its own folder tree in My Drive:

      MACLRN-uploads/
          private/      <- human-confirmed private
          public/       <- human-confirmed public
          unlabeled/    <- needs a human label before training

Settings come from environment variables (set them in Render, never commit them):
  GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET, GOOGLE_REFRESH_TOKEN
  DRIVE_ROOT_FOLDER (optional, default "MACLRN-uploads")
"""
import io
import json
import os
import threading

SCOPE = "https://www.googleapis.com/auth/drive.file"
FOLDER_MIME = "application/vnd.google-apps.folder"
ROOT_NAME = os.getenv("DRIVE_ROOT_FOLDER", "MACLRN-uploads")

_lock = threading.Lock()      # the Google client is not thread-safe, so uploads go one at a time
_service_obj = None
_folder_cache = {}            # (parent_id, name) -> folder id


def is_configured() -> bool:
    return all(os.getenv(k) for k in ("GOOGLE_CLIENT_ID", "GOOGLE_CLIENT_SECRET", "GOOGLE_REFRESH_TOKEN"))


def _service():
    global _service_obj
    if _service_obj is None:
        from google.oauth2.credentials import Credentials
        from googleapiclient.discovery import build
        creds = Credentials(
            None,
            refresh_token=os.environ["GOOGLE_REFRESH_TOKEN"],
            token_uri="https://oauth2.googleapis.com/token",
            client_id=os.environ["GOOGLE_CLIENT_ID"],
            client_secret=os.environ["GOOGLE_CLIENT_SECRET"],
            scopes=[SCOPE],
        )
        _service_obj = build("drive", "v3", credentials=creds, cache_discovery=False)
    return _service_obj


def _folder_id(svc, name, parent_id=None):
    key = (parent_id, name)
    if key in _folder_cache:
        return _folder_cache[key]
    q = f"name = '{name}' and mimeType = '{FOLDER_MIME}' and trashed = false and '{parent_id or 'root'}' in parents"
    found = svc.files().list(q=q, fields="files(id,name)", pageSize=1, spaces="drive").execute().get("files", [])
    if found:
        fid = found[0]["id"]
    else:
        body = {"name": name, "mimeType": FOLDER_MIME}
        if parent_id:
            body["parents"] = [parent_id]
        fid = svc.files().create(body=body, fields="id").execute()["id"]
    _folder_cache[key] = fid
    return fid


def save_image(filename: str, data: bytes, mime: str, label: str, meta: dict) -> dict:
    """Upload one image to MACLRN-uploads/<label>/ and return its Drive info."""
    from googleapiclient.http import MediaIoBaseUpload
    with _lock:
        svc = _service()
        root = _folder_id(svc, ROOT_NAME)
        folder = _folder_id(svc, label, root)
        body = {"name": filename, "parents": [folder], "description": json.dumps(meta)}
        media = MediaIoBaseUpload(io.BytesIO(data), mimetype=mime, resumable=False)
        created = svc.files().create(body=body, media_body=media, fields="id,name").execute()
    return {"drive_file_id": created["id"], "drive_path": f"{ROOT_NAME}/{label}/{created['name']}"}
