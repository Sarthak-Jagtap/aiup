from fastapi import APIRouter

router = APIRouter()

@router.post("/cases")
async def create_case():
    return {"status": "Case created successfully"}
