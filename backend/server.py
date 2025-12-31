from fastapi import FastAPI, APIRouter
from fastapi import HTTPException, Query
import httpx
from urllib.parse import quote

from dotenv import load_dotenv
from starlette.middleware.cors import CORSMiddleware
from motor.motor_asyncio import AsyncIOMotorClient
import os
import logging
from pathlib import Path
from pydantic import BaseModel, Field, ConfigDict
from typing import List
import uuid
from datetime import datetime, timezone


ROOT_DIR = Path(__file__).parent
load_dotenv(ROOT_DIR / '.env')

# MongoDB connection
mongo_url = os.environ['MONGO_URL']
client = AsyncIOMotorClient(mongo_url)
db = client[os.environ['DB_NAME']]

# Create the main app without a prefix
app = FastAPI()

# Create a router with the /api prefix
api_router = APIRouter(prefix="/api")


# Define Models
class StatusCheck(BaseModel):
    model_config = ConfigDict(extra="ignore")  # Ignore MongoDB's _id field
    
    id: str = Field(default_factory=lambda: str(uuid.uuid4()))
    client_name: str
    timestamp: datetime = Field(default_factory=lambda: datetime.now(timezone.utc))

class StatusCheckCreate(BaseModel):
    client_name: str

# Add your routes to the router instead of directly to app
@api_router.get("/")
async def root():
    return {"message": "Hello World"}

@api_router.post("/status", response_model=StatusCheck)
async def create_status_check(input: StatusCheckCreate):
    status_dict = input.model_dump()
    status_obj = StatusCheck(**status_dict)
    
    # Convert to dict and serialize datetime to ISO string for MongoDB
    doc = status_obj.model_dump()
    doc['timestamp'] = doc['timestamp'].isoformat()
    
    _ = await db.status_checks.insert_one(doc)
    return status_obj

@api_router.get("/status", response_model=List[StatusCheck])
async def get_status_checks():
    # Exclude MongoDB's _id field from the query results
    status_checks = await db.status_checks.find({}, {"_id": 0}).to_list(1000)

    # Convert ISO string timestamps back to datetime objects
    for check in status_checks:
        if isinstance(check.get('timestamp'), str):
            check['timestamp'] = datetime.fromisoformat(check['timestamp'])

    return status_checks


@api_router.get("/drive/files")
async def list_drive_files(folder_id: str | None = Query(default=None, description="Google Drive folder id")):
    """List files from a Google Drive folder.

    Uses API-key access, so the folder must be shared publicly (Anyone with the link).
    The API key is kept server-side.

    Returns: { files: [{id,name,mimeType,size,modifiedTime,webViewLink,downloadUrl}] }
    """
    api_key = os.environ.get("GOOGLE_DRIVE_API_KEY")
    default_folder_id = os.environ.get("GOOGLE_DRIVE_FOLDER_ID")
    folder = folder_id or default_folder_id

    if not api_key:
        raise HTTPException(status_code=500, detail="GOOGLE_DRIVE_API_KEY is not configured")
    if not folder:
        raise HTTPException(status_code=400, detail="folder_id is required (or set GOOGLE_DRIVE_FOLDER_ID)")

    q = f"'{folder}' in parents and trashed=false"

    params = {
        "key": api_key,
        "q": q,
        "fields": "files(id,name,mimeType,size,modifiedTime,webViewLink,webContentLink)",
        "pageSize": 100,
        "supportsAllDrives": True,
        "includeItemsFromAllDrives": True,
    }

    url = "https://www.googleapis.com/drive/v3/files"

    try:
        async with httpx.AsyncClient(timeout=20) as client_http:
            resp = await client_http.get(url, params=params)

        if resp.status_code != 200:
            # Pass through Drive error for easier debugging
            try:
                detail = resp.json()
            except Exception:
                detail = resp.text
            raise HTTPException(status_code=resp.status_code, detail=detail)

        data = resp.json() or {}
        files = data.get("files", [])
        normalized = []
        for f in files:
            fid = f.get("id")
            normalized.append(
                {
                    "id": fid,
                    "name": f.get("name"),
                    "mimeType": f.get("mimeType"),
                    "size": f.get("size"),
                    "modifiedTime": f.get("modifiedTime"),
                    "webViewLink": f.get("webViewLink"),
                    "downloadUrl": f.get("webContentLink")
                    or (
                        f"https://drive.google.com/uc?export=download&id={quote(fid)}"
                        if fid
                        else None
                    ),
                }
            )

        return {"files": normalized}
    except HTTPException:
        raise
    except Exception as e:
        logger.exception("Failed to list Drive files")
        raise HTTPException(status_code=500, detail=str(e))

# Include the router in the main app
app.include_router(api_router)

app.add_middleware(
    CORSMiddleware,
    allow_credentials=True,
    allow_origins=os.environ.get('CORS_ORIGINS', '*').split(','),
    allow_methods=["*"],
    allow_headers=["*"],
)

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

@app.on_event("shutdown")
async def shutdown_db_client():
    client.close()