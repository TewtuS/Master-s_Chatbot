# Open this project locally (Windows)

Cloud chat cannot receive multi‑GB files. Open the same branch on your PC, then drop files into `backend/raw_large/`.

## 1. Install / open Cursor Desktop
Use the installed Cursor app (not cursor.com in a browser).

## 2. Get the repo
In **PowerShell** or Cursor’s terminal:

```powershell
cd $HOME\Documents
git clone https://github.com/TewtuS/Master-s_Chatbot.git
cd Master-s_Chatbot
git fetch origin
git checkout cursor/person4-join-backend-85e8
git pull origin cursor/person4-join-backend-85e8
```

If you already cloned it:

```powershell
cd path\to\Master-s_Chatbot
git fetch origin
git checkout cursor/person4-join-backend-85e8
git pull origin cursor/person4-join-backend-85e8
```

## 3. Open the folder in Cursor Desktop
- **Ctrl+K**, then **Ctrl+O**
- or **Ctrl+Shift+P** → `Open Folder`
- Select the `Master-s_Chatbot` folder

## 4. Drop your large files
In the left file tree open:

`backend/raw_large/`

Copy these in (drag from Explorer):

- `reviews_image_filtered_v2.jsonl`
- `image_features_available_v2.jsonl`

## 5. Tell the agent (or run yourself)

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python scripts/ingest_large.py
```

After that, `backend/inputs/` will have the subsetted `01` + `03`, and `backend/outputs/` will have the joined `04`.
