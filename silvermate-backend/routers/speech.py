"""
speech.py — Speech Recognition API (Placeholder)
Currently not in use - device STT is handled client-side
"""

from fastapi import APIRouter
from fastapi.responses import JSONResponse

router = APIRouter(prefix="/api/speech", tags=["speech"])


@router.get("/supported-languages")
async def get_supported_languages():
    """
    Get list of supported languages for speech recognition.
    """
    return JSONResponse({
        "languages": [
            {"code": "hi", "name": "Hindi", "native": "हिंदी"},
            {"code": "en", "name": "English", "native": "English"},
            {"code": "ta", "name": "Tamil", "native": "தமிழ்"},
            {"code": "te", "name": "Telugu", "native": "తెలుగు"},
            {"code": "mr", "name": "Marathi", "native": "मराठी"},
            {"code": "gu", "name": "Gujarati", "native": "ગુજરાતી"},
            {"code": "bn", "name": "Bengali", "native": "বাংলা"},
        ],
        "default": "en",
        "note": "Speech recognition is handled client-side on the device"
    })